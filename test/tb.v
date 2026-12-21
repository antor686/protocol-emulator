`timescale 1ns/1ps
module tb;
    reg clk = 1'b0;
    always #5 clk = ~clk;
    reg rst_n = 1'b0;
    reg ena = 1'b1;
    reg [7:0] ui_in = 8'h00;
    reg [7:0] uio_in = 8'h0f;
    wire [7:0] uo_out, uio_out, uio_oe;

    tt_um_antor686_protocol_emulator dut (
        .ui_in(ui_in), .uo_out(uo_out), .uio_in(uio_in),
        .uio_out(uio_out), .uio_oe(uio_oe), .ena(ena),
        .clk(clk), .rst_n(rst_n)
    );

    // Standalone decoder unit-test instance.
    reg [31:0] dec_instruction = 32'h0;
    wire [5:0] dec_opcode;
    wire [2:0] dec_a, dec_b, dec_c;
    wire signed [16:0] dec_immediate;
    wire dec_illegal;
    instruction_decoder decoder_dut (
        .instruction(dec_instruction), .opcode(dec_opcode),
        .reg_a(dec_a), .reg_b(dec_b), .reg_c(dec_c),
        .immediate(dec_immediate), .illegal(dec_illegal)
    );

    // Standalone register-bank unit-test instance.
    reg [2:0] rb_ra = 0, rb_rb = 0, rb_wa = 0;
    reg rb_we = 0;
    reg [31:0] rb_wdata = 0;
    wire [31:0] rb_rdata_a, rb_rdata_b;
    register_bank register_bank_dut (
        .clk(clk), .rst_n(rst_n), .read_addr_a(rb_ra),
        .read_addr_b(rb_rb), .read_data_a(rb_rdata_a),
        .read_data_b(rb_rdata_b), .write_enable(rb_we),
        .write_addr(rb_wa), .write_data(rb_wdata)
    );

    // Standalone FIFO unit-test instance.
    reg fifo_wr_en = 0, fifo_rd_en = 0, fifo_clear = 0;
    reg [31:0] fifo_wr_data = 0;
    wire [31:0] fifo_rd_data;
    wire fifo_full, fifo_empty, fifo_overflow, fifo_underflow;
    wire [4:0] fifo_occupancy;
    fifo_sync fifo_dut (
        .clk(clk), .rst_n(rst_n), .wr_en(fifo_wr_en),
        .wr_data(fifo_wr_data), .rd_en(fifo_rd_en),
        .rd_data(fifo_rd_data), .full(fifo_full), .empty(fifo_empty),
        .occupancy(fifo_occupancy), .overflow(fifo_overflow),
        .underflow(fifo_underflow), .clear_errors(fifo_clear)
    );


    // Standalone GPIO controller unit-test instance.
    reg [11:0] gpio_physical_in = 12'b0;
    wire [11:0] gpio_physical_out, gpio_physical_oe;
    reg [23:0] gpio_e0_out = 24'b0, gpio_e0_oe = 24'b0;
    reg [23:0] gpio_e1_out = 24'b0, gpio_e1_oe = 24'b0;
    wire [23:0] gpio_logical_in, gpio_rise, gpio_fall;
    reg [95:0] gpio_pin_map = 96'b0;
    reg [23:0] gpio_owner = 24'b0, gpio_inv_in = 24'b0, gpio_inv_out = 24'b0;
    wire gpio_ownership_fault;
    gpio_controller gpio_dut (
        .clk(clk), .rst_n(rst_n), .physical_in(gpio_physical_in),
        .physical_out(gpio_physical_out), .physical_oe(gpio_physical_oe),
        .engine0_out(gpio_e0_out), .engine0_oe(gpio_e0_oe),
        .engine1_out(gpio_e1_out), .engine1_oe(gpio_e1_oe),
        .logical_in(gpio_logical_in), .pin_map(gpio_pin_map),
        .owner_engine1(gpio_owner), .invert_in(gpio_inv_in),
        .invert_out(gpio_inv_out), .ownership_fault(gpio_ownership_fault),
        .rising_edge(gpio_rise), .falling_edge(gpio_fall)
    );

    initial begin
        #25 rst_n = 1'b1;
    end
endmodule
