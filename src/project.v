/*
 * Programmable protocol emulator - initial processor core.
 * Copyright (c) 2026
 * SPDX-License-Identifier: Apache-2.0
 */
`default_nettype none

module tt_um_antor686_protocol_emulator (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);
    wire [7:0] gpio_out;
    wire [7:0] gpio_oe;
    wire running;
    wire [3:0] pc_status;

    // ui_in[7] = program write enable
    // ui_in[6] = byte select (0 low byte, 1 high byte)
    // ui_in[5] = start (rising edge)
    // ui_in[4] = stop
    // ui_in[3:0] = instruction word address
    reg start_d;
    wire start_pulse = ui_in[5] & ~start_d;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            start_d <= 1'b0;
        else
            start_d <= ui_in[5];
    end

    processor cpu (
        .clk(clk),
        .rst_n(rst_n),
        .prog_we(ui_in[7]),
        .prog_byte_sel(ui_in[6]),
        .prog_addr(ui_in[3:0]),
        .prog_data(uio_in),
        .start(start_pulse),
        .stop(ui_in[4]),
        .gpio_in(uio_in),
        .gpio_out(gpio_out),
        .gpio_oe(gpio_oe),
        .running(running),
        .pc_status(pc_status)
    );

    assign uio_out = gpio_out;
    assign uio_oe  = running ? gpio_oe : 8'h00;

    // Status: bit 0 running; bits 4:1 current PC; bit 7 design enabled.
    assign uo_out = {ena, 2'b00, pc_status, running};

endmodule

`default_nettype wire
