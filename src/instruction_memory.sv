`default_nettype none
// 256 x 32 shared instruction SRAM built from two IHP 256 x 16 macros.
// The physical SRAM is single-port. The two engines share it through a
// request/grant arbiter in protocol_emulator_top. Host writes are broadcast.
module instruction_memory (
    input logic clk,
    input logic read_enable,
    input logic [7:0] read_addr,
    output logic [31:0] read_data,
    input logic write_enable,
    input logic [7:0] write_addr,
    input logic [31:0] write_data
);
    wire [15:0] lo_q, hi_q;
    wire [7:0] addr = write_enable ? write_addr : read_addr;
    wire men = write_enable | read_enable;
    RM_IHPSG13_1P_256x16_c2_bm_bist imem_lo (
        .A_CLK(clk), .A_MEN(men), .A_WEN(write_enable), .A_REN(~write_enable),
        .A_ADDR(addr), .A_DIN(write_data[15:0]), .A_DLY(1'b1),
        .A_DOUT(lo_q), .A_BM(16'hffff),
        .A_BIST_CLK(1'b0), .A_BIST_EN(1'b0), .A_BIST_MEN(1'b0),
        .A_BIST_WEN(1'b0), .A_BIST_REN(1'b0), .A_BIST_ADDR(8'd0),
        .A_BIST_DIN(16'd0), .A_BIST_BM(16'd0)
    );
    RM_IHPSG13_1P_256x16_c2_bm_bist imem_hi (
        .A_CLK(clk), .A_MEN(men), .A_WEN(write_enable), .A_REN(~write_enable),
        .A_ADDR(addr), .A_DIN(write_data[31:16]), .A_DLY(1'b1),
        .A_DOUT(hi_q), .A_BM(16'hffff),
        .A_BIST_CLK(1'b0), .A_BIST_EN(1'b0), .A_BIST_MEN(1'b0),
        .A_BIST_WEN(1'b0), .A_BIST_REN(1'b0), .A_BIST_ADDR(8'd0),
        .A_BIST_DIN(16'd0), .A_BIST_BM(16'd0)
    );
    always_comb read_data = {hi_q, lo_q};
endmodule
`default_nettype wire
