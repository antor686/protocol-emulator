`default_nettype none
// 256 x 32 shared instruction SRAM built from two IHP 256 x 16 macros.
//
// The foundry macro is single-port and has a comparatively demanding input
// hold window. All SRAM command/address/data inputs are therefore captured
// on the falling edge. The macro consumes that registered request on the next
// rising edge. This preserves the existing one-cycle synchronous read/write
// behavior while giving the macro inputs a half-cycle of settling time.
module instruction_memory (
    input  logic        clk,
    input  logic        rst_n,
    input  logic        read_enable,
    input  logic [7:0]  read_addr,
    output logic [31:0] read_data,
    input  logic        write_enable,
    input  logic [7:0]  write_addr,
    input  logic [31:0] write_data
);
    wire [15:0] lo_q, hi_q;

    logic [7:0]  sram_addr_q;
    logic        sram_men_q;
    logic        sram_wen_q;
    logic        sram_ren_q;
    logic [31:0] sram_wdata_q;

    // Source signals are produced by positive-edge logic (host SPI interface
    // and execution engines). Sampling at the falling edge moves the SRAM
    // input paths away from the macro's tight same-edge hold requirement.
    // A write request remains asserted for the half-cycle after word_valid,
    // so the macro still commits it on the immediately following rising edge.
    always_ff @(negedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sram_addr_q  <= 8'd0;
            sram_men_q   <= 1'b0;
            sram_wen_q   <= 1'b0;
            sram_ren_q   <= 1'b0;
            sram_wdata_q <= 32'd0;
        end else begin
            sram_addr_q  <= write_enable ? write_addr : read_addr;
            sram_men_q   <= write_enable | read_enable;
            sram_wen_q   <= write_enable;
            sram_ren_q   <= read_enable & ~write_enable;
            sram_wdata_q <= write_data;
        end
    end

    RM_IHPSG13_1P_256x16_c2_bm_bist imem_lo (
        .A_CLK(clk), .A_MEN(sram_men_q), .A_WEN(sram_wen_q),
        .A_REN(sram_ren_q), .A_ADDR(sram_addr_q),
        .A_DIN(sram_wdata_q[15:0]), .A_DLY(1'b1),
        .A_DOUT(lo_q), .A_BM(16'hffff),
        .A_BIST_CLK(1'b0), .A_BIST_EN(1'b0), .A_BIST_MEN(1'b0),
        .A_BIST_WEN(1'b0), .A_BIST_REN(1'b0), .A_BIST_ADDR(8'd0),
        .A_BIST_DIN(16'd0), .A_BIST_BM(16'd0)
    );

    RM_IHPSG13_1P_256x16_c2_bm_bist imem_hi (
        .A_CLK(clk), .A_MEN(sram_men_q), .A_WEN(sram_wen_q),
        .A_REN(sram_ren_q), .A_ADDR(sram_addr_q),
        .A_DIN(sram_wdata_q[31:16]), .A_DLY(1'b1),
        .A_DOUT(hi_q), .A_BM(16'hffff),
        .A_BIST_CLK(1'b0), .A_BIST_EN(1'b0), .A_BIST_MEN(1'b0),
        .A_BIST_WEN(1'b0), .A_BIST_REN(1'b0), .A_BIST_ADDR(8'd0),
        .A_BIST_DIN(16'd0), .A_BIST_BM(16'd0)
    );

    always_comb read_data = {hi_q, lo_q};
endmodule
`default_nettype wire
