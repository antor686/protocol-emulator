`default_nettype none
// Reduced bring-up top: one programmable engine, 12 physical GPIOs,
// 4-entry TX/RX FIFOs, and the IHP instruction SRAM.
module protocol_emulator_top(
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);
    logic reset_n;
    reset_controller rc(.clk(clk), .rst_n(rst_n), .reset_n(reset_n));

    logic host_miso, host_cmd_valid, host_word_valid;
    logic [7:0] host_cmd, host_addr, host_len, host_word_index;
    logic [31:0] host_word_data, host_read_word;
    host_spi_interface host(
        .clk(clk), .rst_n(reset_n), .cs_n(uio_in[0]), .sclk(uio_in[1]),
        .mosi(uio_in[2]), .miso(host_miso), .cmd_valid(host_cmd_valid),
        .command(host_cmd), .address(host_addr), .length(host_len),
        .word_valid(host_word_valid), .word_index(host_word_index),
        .word_data(host_word_data), .read_word(host_read_word)
    );

    logic [7:0] engine_pc, imem_addr;
    logic imem_read, imem_grant, imem_write;
    logic [31:0] instruction, imem_write_data;
    logic [7:0] imem_write_addr;
    logic engine_running, engine_halted, engine_fault, timeout_flag, irq_event;
    logic [31:0] cycle_count;
    logic [11:0] gpio_in, gpio_out, gpio_oe;
    logic rx_push, tx_pop;
    logic [31:0] rx_push_data, tx_data, rx_data;
    logic tx_full, tx_empty, rx_full, rx_empty;
    logic [2:0] tx_count, rx_count;
    logic tx_overflow, tx_underflow, rx_overflow, rx_underflow;
    logic host_fifo_read_d;
    logic [31:0] host_rx_read_reg;
    logic host_rx_read_valid;
    logic [31:0] start_pc_reg;
    logic start_pulse, stop_pulse, reset_pulse;
    logic engine_reset_n;
    logic [7:0] mem_addr;
    logic mem_read_enable;

    assign gpio_in = {uio_in[7:4], ui_in};
    assign imem_write = host_word_valid && (host_cmd == 8'h03) &&
                        !engine_running &&
                        (({1'b0,host_addr} + {1'b0,host_word_index}) < 9'd256);
    assign imem_write_addr = host_addr + host_word_index;
    assign imem_write_data = host_word_data;

    // Single engine owns the SRAM read port. Host reads are allowed only
    // while the engine is stopped.
    wire host_imem_read = host_cmd_valid && (host_cmd == 8'h04) && !engine_running;
    assign imem_grant = imem_read;
    assign mem_read_enable = imem_read || host_imem_read;
    assign mem_addr = imem_read ? imem_addr : host_addr;

    instruction_memory imem(
        .clk(clk), .rst_n(reset_n), .read_enable(mem_read_enable),
        .read_addr(mem_addr), .read_data(instruction),
        .write_enable(imem_write), .write_addr(imem_write_addr),
        .write_data(imem_write_data)
    );

    assign engine_reset_n = reset_n && !reset_pulse;
    execution_engine #(.ENGINE_ID(0), .GPIO_WIDTH(12)) engine0(
        .clk(clk), .rst_n(engine_reset_n), .start(start_pulse),
        .stop(stop_pulse), .start_pc(start_pc_reg[7:0]),
        .instruction(instruction), .imem_grant(imem_grant),
        .gpio_in(gpio_in), .imem_addr(imem_addr), .imem_read(imem_read),
        .gpio_out(gpio_out), .gpio_oe(gpio_oe),
        .rx_push(rx_push), .rx_push_data(rx_push_data), .rx_full(rx_full),
        .tx_empty(tx_empty), .tx_data(tx_data), .tx_pop(tx_pop),
        .halted(engine_halted), .running(engine_running), .fault(engine_fault),
        .timeout_flag(timeout_flag), .irq_event(irq_event), .pc(engine_pc),
        .cycle_count(cycle_count)
    );

    // Keep the streaming interface useful while reducing each FIFO from
    // 16 words to 4 words for this physical bring-up iteration.
    fifo_sync #(.WIDTH(32), .DEPTH(4), .ADDR_WIDTH(2)) tx_fifo(
        .clk(clk), .rst_n(reset_n),
        .wr_en(host_word_valid && host_cmd == 8'h05), .wr_data(host_word_data),
        .rd_en(tx_pop), .rd_data(tx_data), .full(tx_full), .empty(tx_empty),
        .occupancy(tx_count), .overflow(tx_overflow), .underflow(tx_underflow),
        .clear_errors(1'b0)
    );
    fifo_sync #(.WIDTH(32), .DEPTH(4), .ADDR_WIDTH(2)) rx_fifo(
        .clk(clk), .rst_n(reset_n), .wr_en(rx_push), .wr_data(rx_push_data),
        .rd_en(host_fifo_read_d), .rd_data(rx_data), .full(rx_full), .empty(rx_empty),
        .occupancy(rx_count), .overflow(rx_overflow), .underflow(rx_underflow),
        .clear_errors(1'b0)
    );

    always_ff @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            start_pc_reg <= 32'd0;
            start_pulse <= 1'b0;
            stop_pulse <= 1'b0;
            reset_pulse <= 1'b0;
            host_fifo_read_d <= 1'b0;
            host_rx_read_reg <= 32'd0;
            host_rx_read_valid <= 1'b0;
        end else begin
            start_pulse <= 1'b0;
            stop_pulse <= 1'b0;
            reset_pulse <= 1'b0;
            host_fifo_read_d <= host_cmd_valid && (host_cmd == 8'h06);
            if (host_fifo_read_d) begin
                host_rx_read_reg <= rx_data;
                host_rx_read_valid <= !rx_empty;
            end
            if (host_word_valid && host_cmd == 8'h01 && host_addr == 8'h12)
                start_pc_reg <= host_word_data;
            if (host_word_valid && host_cmd == 8'h07) begin
                start_pulse <= host_word_data[0];
                stop_pulse <= host_word_data[1];
                reset_pulse <= host_word_data[2];
            end
        end
    end

    always_comb begin
        case (host_cmd)
            8'h02: begin
                case (host_addr)
                    8'h00: host_read_word = 32'h50454d55;
                    8'h10: host_read_word = {30'b0,engine_fault,engine_running};
                    8'h12: host_read_word = {24'b0,engine_pc};
                    8'h13: host_read_word = cycle_count;
                    8'h14: host_read_word = {27'b0,tx_full,tx_empty,tx_count};
                    8'h15: host_read_word = {27'b0,rx_full,rx_empty,rx_count};
                    default: host_read_word = 32'hBAD0_0001;
                endcase
            end
            8'h04: host_read_word = engine_running ? 32'hBAD0_0002 : instruction;
            8'h06: host_read_word = host_rx_read_valid ? host_rx_read_reg : 32'hBAD0_0004;
            8'h08: host_read_word = {28'b0,engine_fault,engine_running,engine_halted,1'b0};
            default: host_read_word = 32'hBAD0_0001;
        endcase
    end

    // 12 direct GPIOs: ui_in[7:0] are input-only; uio_in/out[7:4]
    // are bidirectional. Remaining logical channels are disabled.
    assign uo_out = ena ? (gpio_out[7:0] & gpio_oe[7:0]) : 8'h00;
    assign uio_out = ena ? {gpio_out[11:8], host_miso, 3'b000} : 8'h00;
    assign uio_oe  = ena ? {gpio_oe[11:8], ~uio_in[0], 3'b000} : 8'h00;
endmodule

module tt_um_antor686_protocol_emulator(
    input wire [7:0] ui_in, output wire [7:0] uo_out,
    input wire [7:0] uio_in, output wire [7:0] uio_out,
    output wire [7:0] uio_oe, input wire ena, input wire clk, input wire rst_n
);
    protocol_emulator_top core(
        .ui_in(ui_in), .uo_out(uo_out), .uio_in(uio_in),
        .uio_out(uio_out), .uio_oe(uio_oe), .ena(ena), .clk(clk), .rst_n(rst_n)
    );
endmodule
`default_nettype wire
