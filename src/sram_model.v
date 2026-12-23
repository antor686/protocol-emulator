`default_nettype none
// Behavioral model for RTL simulation only. This is not a replacement for
// the foundry SRAM model during signoff. Macro has synchronous read/write.
`ifdef SIM
module RM_IHPSG13_1P_256x16_c2_bm_bist (
    input wire A_CLK, input wire A_MEN, input wire A_WEN, input wire A_REN,
    input wire [7:0] A_ADDR, input wire [15:0] A_DIN, input wire A_DLY,
    output reg [15:0] A_DOUT, input wire [15:0] A_BM,
    input wire A_BIST_CLK, input wire A_BIST_EN, input wire A_BIST_MEN,
    input wire A_BIST_WEN, input wire A_BIST_REN,
    input wire [7:0] A_BIST_ADDR, input wire [15:0] A_BIST_DIN,
    input wire [15:0] A_BIST_BM
);
    reg [15:0] mem [0:255];
    integer i;
    initial begin A_DOUT=16'd0; for (i=0;i<256;i=i+1) mem[i]=16'd0; end
    always @(posedge A_CLK) begin
        if (A_MEN && A_WEN) begin
            if (A_BM[0]) mem[A_ADDR][0] <= A_DIN[0];
            if (A_BM[1]) mem[A_ADDR][1] <= A_DIN[1];
            if (A_BM[2]) mem[A_ADDR][2] <= A_DIN[2];
            if (A_BM[3]) mem[A_ADDR][3] <= A_DIN[3];
            if (A_BM[4]) mem[A_ADDR][4] <= A_DIN[4];
            if (A_BM[5]) mem[A_ADDR][5] <= A_DIN[5];
            if (A_BM[6]) mem[A_ADDR][6] <= A_DIN[6];
            if (A_BM[7]) mem[A_ADDR][7] <= A_DIN[7];
            if (A_BM[8]) mem[A_ADDR][8] <= A_DIN[8];
            if (A_BM[9]) mem[A_ADDR][9] <= A_DIN[9];
            if (A_BM[10]) mem[A_ADDR][10] <= A_DIN[10];
            if (A_BM[11]) mem[A_ADDR][11] <= A_DIN[11];
            if (A_BM[12]) mem[A_ADDR][12] <= A_DIN[12];
            if (A_BM[13]) mem[A_ADDR][13] <= A_DIN[13];
            if (A_BM[14]) mem[A_ADDR][14] <= A_DIN[14];
            if (A_BM[15]) mem[A_ADDR][15] <= A_DIN[15];
        end else if (A_MEN && A_REN) A_DOUT <= mem[A_ADDR];
    end
endmodule
`endif
`default_nettype wire
