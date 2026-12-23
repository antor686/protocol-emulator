`default_nettype none
module execution_engine #(
    parameter ENGINE_ID = 0
) (
    input  logic        clk,
    input  logic        rst_n,
    input  logic        start,
    input  logic        stop,
    input  logic [7:0]  start_pc,
    input  logic [31:0] instruction,
    input  logic        imem_grant,
    input  logic [23:0] gpio_in,
    output logic [7:0]  imem_addr,
    output logic        imem_read,
    output logic [23:0] gpio_out,
    output logic [23:0] gpio_oe,
    output logic        rx_push,
    output logic [31:0] rx_push_data,
    input  logic        rx_full,
    input  logic        tx_empty,
    input  logic [31:0] tx_data,
    output logic        tx_pop,
    output logic        halted,
    output logic        running,
    output logic        fault,
    output logic        timeout_flag,
    output logic        irq_event,
    output logic [7:0]  pc,
    output logic [31:0] cycle_count
);
    localparam logic [1:0] S_FETCH = 2'd0;
    localparam logic [1:0] S_EXEC  = 2'd1;
    localparam logic [1:0] S_DELAY = 2'd2;
    localparam logic [1:0] S_WAIT  = 2'd3;

    logic [1:0] state;
    logic [5:0] opcode;
    logic [2:0] reg_a, reg_b, reg_c;
    logic signed [16:0] immediate;
    logic illegal_instruction;
    logic [2:0] bank_read_addr_a, bank_read_addr_b;
    logic [31:0] bank_read_data_a, bank_read_data_b;
    logic bank_write_enable;
    logic [2:0] bank_write_addr;
    logic [31:0] bank_write_data;
    logic [31:0] alu_result;
    logic alu_zero;
    logic [31:0] operand_a, operand_b, operand_c;
    logic is_three_operand;
    logic [31:0] delay_remaining;
    logic [31:0] wait_elapsed;
    logic signed [18:0] branch_target;
    logic [31:0] scratch [0:31];
    logic [23:0] gpio_out_reg, gpio_oe_reg;
    integer i;

    instruction_decoder decoder (
        .instruction(instruction), .opcode(opcode), .reg_a(reg_a),
        .reg_b(reg_b), .reg_c(reg_c), .immediate(immediate),
        .illegal(illegal_instruction)
    );

    assign is_three_operand = (opcode >= 6'h03 && opcode <= 6'h09);
    assign bank_read_addr_a = is_three_operand ? reg_b : reg_a;
    assign bank_read_addr_b = is_three_operand ? reg_c : reg_b;
    assign operand_a = bank_read_data_a;
    assign operand_b = is_three_operand ? bank_read_data_a : bank_read_data_b;
    assign operand_c = bank_read_data_b;
    assign branch_target = $signed({11'd0, pc}) + 19'sd1 + immediate;

    register_bank registers (
        .clk(clk), .rst_n(rst_n),
        .read_addr_a(bank_read_addr_a), .read_addr_b(bank_read_addr_b),
        .read_data_a(bank_read_data_a), .read_data_b(bank_read_data_b),
        .write_enable(bank_write_enable), .write_addr(bank_write_addr),
        .write_data(bank_write_data)
    );

    execution_alu alu (
        .opcode(opcode), .a(operand_a), .b(operand_b), .c(operand_c),
        .result(alu_result), .zero(alu_zero)
    );

    always_comb begin
        bank_write_enable = 1'b0;
        bank_write_addr = reg_a;
        bank_write_data = 32'b0;
        if (running && state == S_EXEC && !illegal_instruction) begin
            case (opcode)
                6'h01: begin bank_write_enable = 1'b1; bank_write_data = {{15{immediate[16]}}, immediate}; end
                6'h02, 6'h03, 6'h04, 6'h05, 6'h06, 6'h07, 6'h08, 6'h09, 6'h12: begin
                    bank_write_enable = 1'b1;
                    bank_write_data = alu_result;
                end
                6'h0d: begin
                    if (immediate >= 0 && immediate < 24) begin
                        bank_write_enable = 1'b1;
                        bank_write_data = {31'b0, gpio_in[immediate[4:0]]};
                    end
                end
                6'h14: begin
                    if (!tx_empty) begin bank_write_enable = 1'b1; bank_write_data = tx_data; end
                end
                6'h17: begin
                    if (immediate >= 0 && immediate < 32) begin
                        bank_write_enable = 1'b1;
                        bank_write_data = scratch[immediate[4:0]];
                    end
                end
                default: begin bank_write_enable = 1'b0; bank_write_data = 32'b0; end
            endcase
        end
    end

    assign imem_addr = pc;
    assign imem_read = (state == S_FETCH) && running;
    assign gpio_out = gpio_out_reg;
    assign gpio_oe = gpio_oe_reg;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_FETCH;
            pc <= 8'd0;
            running <= 1'b0;
            halted <= 1'b1;
            fault <= 1'b0;
            timeout_flag <= 1'b0;
            irq_event <= 1'b0;
            cycle_count <= 32'd0;
            delay_remaining <= 32'd0;
            wait_elapsed <= 32'd0;
            gpio_out_reg <= 24'd0;
            gpio_oe_reg <= 24'd0;
            rx_push <= 1'b0;
            rx_push_data <= 32'd0;
            tx_pop <= 1'b0;
            for (i = 0; i < 32; i = i + 1) scratch[i] <= 32'd0;
        end else begin
            rx_push <= 1'b0;
            tx_pop <= 1'b0;
            irq_event <= 1'b0;

            if (start && !running) begin
                pc <= start_pc;
                wait_elapsed <= 32'd0;
                delay_remaining <= 32'd0;
                running <= 1'b1;
                halted <= 1'b0;
                state <= S_FETCH;
            end
            if (stop) begin
                running <= 1'b0;
                halted <= 1'b1;
                state <= S_FETCH;
            end

            if (running && !stop) begin
                case (state)
                    S_FETCH: if (imem_grant) state <= S_EXEC;
                    S_EXEC: begin
                        cycle_count <= cycle_count + 1'b1;
                        if (illegal_instruction) begin
                            fault <= 1'b1;
                            running <= 1'b0;
                            halted <= 1'b1;
                        end else begin
                            case (opcode)
                                6'h00: begin pc <= pc + 1'b1; state <= S_FETCH; end
                                6'h01, 6'h02, 6'h03, 6'h04, 6'h05, 6'h06, 6'h07, 6'h08, 6'h09, 6'h0d, 6'h12, 6'h14, 6'h17: begin
                                    if (opcode == 6'h0d && (immediate < 0 || immediate >= 24)) fault <= 1'b1;
                                    if (opcode == 6'h17 && (immediate < 0 || immediate >= 32)) fault <= 1'b1;
                                    if (opcode == 6'h14 && tx_empty) begin
                                        state <= S_EXEC;
                                    end else begin
                                        if (opcode == 6'h14) tx_pop <= 1'b1;
                                        pc <= pc + 1'b1;
                                        state <= S_FETCH;
                                    end
                                end
                                6'h0a: begin
                                    if (branch_target < 0 || branch_target > 255) begin fault <= 1'b1; running <= 1'b0; halted <= 1'b1; end
                                    else pc <= branch_target[7:0];
                                    state <= S_FETCH;
                                end
                                6'h0b: begin
                                    if (operand_a == 0 && (branch_target < 0 || branch_target > 255)) begin fault <= 1'b1; running <= 1'b0; halted <= 1'b1; end
                                    else if (operand_a == 0) pc <= branch_target[7:0];
                                    else pc <= pc + 1'b1;
                                    state <= S_FETCH;
                                end
                                6'h0c: begin
                                    if (operand_a != 0 && (branch_target < 0 || branch_target > 255)) begin fault <= 1'b1; running <= 1'b0; halted <= 1'b1; end
                                    else if (operand_a != 0) pc <= branch_target[7:0];
                                    else pc <= pc + 1'b1;
                                    state <= S_FETCH;
                                end
                                6'h0e: begin
                                    if (immediate >= 0 && immediate < 24) gpio_out_reg[immediate[4:0]] <= operand_a[0];
                                    else fault <= 1'b1;
                                    pc <= pc + 1'b1; state <= S_FETCH;
                                end
                                6'h0f: begin
                                    if (immediate >= 0 && immediate < 24) gpio_oe_reg[immediate[4:0]] <= operand_a[0];
                                    else fault <= 1'b1;
                                    pc <= pc + 1'b1; state <= S_FETCH;
                                end
                                6'h10: begin
                                    if (operand_a >= 24) begin fault <= 1'b1; pc <= pc + 1'b1; state <= S_FETCH; end
                                    else if (gpio_in[operand_a[4:0]] == operand_c[0]) begin
                                        pc <= pc + 1'b1; state <= S_FETCH; wait_elapsed <= 0;
                                    end else if (immediate < 0 || (immediate != 0 && (wait_elapsed + 1) >= immediate)) begin
                                        timeout_flag <= 1'b1; pc <= pc + 1'b1; state <= S_FETCH; wait_elapsed <= 0;
                                    end else begin wait_elapsed <= wait_elapsed + 1'b1; state <= S_EXEC; end
                                end
                                6'h11: begin
                                    if (immediate < 0) begin fault <= 1'b1; pc <= pc + 1'b1; state <= S_FETCH; end
                                    else begin
                                        delay_remaining <= immediate;
                                        pc <= pc + 1'b1;
                                        if (immediate == 0) state <= S_FETCH; else state <= S_DELAY;
                                    end
                                end
                                6'h13: begin
                                    if (!rx_full) begin rx_push <= 1'b1; rx_push_data <= operand_a; pc <= pc + 1'b1; state <= S_FETCH; end
                                end
                                6'h15: begin irq_event <= 1'b1; pc <= pc + 1'b1; state <= S_FETCH; end
                                6'h16: begin running <= 1'b0; halted <= 1'b1; pc <= pc + 1'b1; state <= S_FETCH; end
                                6'h18: begin
                                    if (immediate >= 0 && immediate < 32) scratch[immediate[4:0]] <= operand_a;
                                    else fault <= 1'b1;
                                    pc <= pc + 1'b1; state <= S_FETCH;
                                end
                                default: begin fault <= 1'b1; running <= 1'b0; halted <= 1'b1; end
                            endcase
                        end
                    end
                    S_DELAY: begin
                        cycle_count <= cycle_count + 1'b1;
                        if (delay_remaining <= 1) begin delay_remaining <= 0; state <= S_FETCH; end
                        else delay_remaining <= delay_remaining - 1'b1;
                    end
                    S_WAIT: begin cycle_count <= cycle_count + 1'b1; state <= S_EXEC; end
                    default: state <= S_FETCH;
                endcase
            end
        end
    end
endmodule
`default_nettype wire
