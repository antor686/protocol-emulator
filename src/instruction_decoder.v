`default_nettype none

module instruction_decoder (
    input  wire [15:0] instr,
    output wire [3:0]  opcode,
    output wire [1:0]  rd,
    output wire [1:0]  rs,
    output wire [7:0]  imm
);
    assign opcode = instr[15:12];
    assign rd     = instr[11:10];
    assign rs     = instr[9:8];
    assign imm    = instr[7:0];
endmodule

`default_nettype wire
