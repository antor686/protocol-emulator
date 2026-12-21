`default_nettype none
module instruction_decoder(
 input logic [31:0] instruction,
 output logic [5:0] opcode, output logic [2:0] reg_a, reg_b, reg_c,
 output logic signed [16:0] immediate, output logic illegal
);
 always_comb begin
  opcode=instruction[31:26]; reg_a=instruction[25:23]; reg_b=instruction[22:20]; reg_c=instruction[19:17]; immediate=$signed(instruction[16:0]);
  illegal=(opcode>6'h18);
 end
endmodule
`default_nettype wire
