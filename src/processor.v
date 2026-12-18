`default_nettype none

module processor (
    input  wire       clk,
    input  wire       rst_n,

    // Host programming/control interface. Address is 4 bits: 16 words.
    input  wire       prog_we,
    input  wire       prog_byte_sel,
    input  wire [3:0] prog_addr,
    input  wire [7:0] prog_data,
    input  wire       start,
    input  wire       stop,

    // GPIO interface
    input  wire [7:0] gpio_in,
    output reg  [7:0] gpio_out,
    output reg  [7:0] gpio_oe,

    output reg        running,
    output reg  [3:0] pc_status
);
    localparam OP_NOP  = 4'h0;
    localparam OP_LDI  = 4'h1;
    localparam OP_MOV  = 4'h2;
    localparam OP_ADDI = 4'h3;
    localparam OP_ANDI = 4'h4;
    localparam OP_XORI = 4'h5;
    localparam OP_ORI  = 4'h6;
    localparam OP_NOT  = 4'h7;
    localparam OP_IN   = 4'h8;
    localparam OP_OUT  = 4'h9;
    localparam OP_DIR  = 4'hA;
    localparam OP_SHL  = 4'hB;
    localparam OP_SHR  = 4'hC;
    localparam OP_WAIT = 4'hD;
    localparam OP_JMP  = 4'hE;
    localparam OP_DJNZ = 4'hF;

    reg [15:0] instr_mem [0:15];
    reg [3:0] pc;
    reg zero_flag;
    reg [15:0] wait_count;
    reg waiting;

    wire [15:0] instr = instr_mem[pc];
    wire [3:0] opcode;
    wire [1:0] rd;
    wire [1:0] rs;
    wire [7:0] imm;
    wire _unused = &{zero_flag, 1'b0};
    instruction_decoder decoder (
        .instr(instr),
        .opcode(opcode),
        .rd(rd),
        .rs(rs),
        .imm(imm)
    );

    wire [7:0] reg_a;
    wire [7:0] reg_b;
    reg        rf_we;
    reg [1:0]  rf_waddr;
    reg [7:0]  rf_wdata;

    register_file rf (
        .clk(clk),
        .rst_n(rst_n),
        .read_addr_a(rd),
        .read_addr_b(rs),
        .read_data_a(reg_a),
        .read_data_b(reg_b),
        .write_enable(rf_we),
        .write_addr(rf_waddr),
        .write_data(rf_wdata)
    );

    wire [7:0] alu_result;
    wire alu_zero;
    alu alu_unit (
        .opcode(opcode),
        .a(reg_a),
        .imm(imm),
        .result(alu_result),
        .zero(alu_zero)
    );

    // Register-file write control is combinational from the current instruction.
    always @* begin
        rf_we    = 1'b0;
        rf_waddr = rd;
        rf_wdata = 8'h00;

        if (running && !waiting && !stop) begin
            case (opcode)
                OP_LDI: begin
                    rf_we = 1'b1;
                    rf_wdata = imm;
                end
                OP_MOV: begin
                    rf_we = 1'b1;
                    rf_wdata = reg_b;
                end
                OP_ADDI, OP_ANDI, OP_XORI, OP_ORI,
                OP_NOT, OP_SHL, OP_SHR: begin
                    rf_we = 1'b1;
                    rf_wdata = alu_result;
                end
                OP_IN: begin
                    rf_we = 1'b1;
                    rf_wdata = gpio_in;
                end
                OP_DJNZ: begin
                    rf_we = 1'b1;
                    rf_wdata = reg_a - 8'd1;
                end
                default: begin
                    rf_we = 1'b0;
                end
            endcase
        end
    end

    // Instruction memory can be programmed while the engine is stopped.
    always @(posedge clk) begin
        if (prog_we && !running) begin
            if (prog_byte_sel)
                instr_mem[prog_addr][15:8] <= prog_data;
            else
                instr_mem[prog_addr][7:0] <= prog_data;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pc         <= 4'h0;
            running    <= 1'b0;
            waiting    <= 1'b0;
            wait_count <= 16'h0000;
            zero_flag  <= 1'b0;
            gpio_out   <= 8'h00;
            gpio_oe    <= 8'h00;
        end else begin
            if (stop) begin
                running <= 1'b0;
                waiting <= 1'b0;
                wait_count <= 16'h0000;
            end else if (start && !running) begin
                pc <= 4'h0;
                running <= 1'b1;
                waiting <= 1'b0;
                wait_count <= 16'h0000;
            end else if (running) begin
                if (waiting) begin
                    if (wait_count <= 16'd1) begin
                        wait_count <= 16'h0000;
                        waiting <= 1'b0;
                    end else begin
                        wait_count <= wait_count - 16'd1;
                    end
                end else begin
                    case (opcode)
                        OP_NOP: pc <= pc + 4'd1;

                        OP_LDI, OP_MOV, OP_ADDI, OP_ANDI,
                        OP_XORI, OP_ORI, OP_NOT, OP_IN,
                        OP_SHL, OP_SHR: begin
                            zero_flag <= (opcode == OP_LDI) ? (imm == 8'h00) :
                                         (opcode == OP_MOV) ? (reg_b == 8'h00) :
                                         (opcode == OP_IN)  ? (gpio_in == 8'h00) :
                                         alu_zero;
                            pc <= pc + 4'd1;
                        end

                        OP_OUT: begin
                            gpio_out <= reg_a;
                            pc <= pc + 4'd1;
                        end

                        OP_DIR: begin
                            gpio_oe <= reg_a;
                            pc <= pc + 4'd1;
                        end

                        OP_WAIT: begin
                            // WAIT 0 represents 256 cycles.
                            wait_count <= (imm == 8'h00) ? 16'd256 : {8'h00, imm};
                            waiting <= 1'b1;
                            pc <= pc + 4'd1;
                        end

                        OP_JMP: begin
                            pc <= imm[3:0];
                        end

                        OP_DJNZ: begin
                            zero_flag <= ((reg_a - 8'd1) == 8'h00);
                            if ((reg_a - 8'd1) != 8'h00)
                                pc <= imm[3:0];
                            else
                                pc <= pc + 4'd1;
                        end

                        default: begin
                            // Undefined instruction: stop safely.
                            running <= 1'b0;
                        end
                    endcase
                end
            end
        end
    end

    // pc_status is a debug/status output; keep it defined while idle too.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            pc_status <= 4'h0;
        else
            pc_status <= pc;
    end

endmodule

`default_nettype wire
