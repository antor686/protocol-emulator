`default_nettype none
module execution_alu(input logic [5:0] opcode,input logic [31:0] a,b,c,output logic [31:0] result,output logic zero);
 always_comb begin
  result=32'b0;
  case(opcode)
   6'h01: result={{15{1'b0}},17'b0};
   6'h02: result=b;
   6'h03: result=b+c;
   6'h04: result=b-c;
   6'h05: result=b&c;
   6'h06: result=b|c;
   6'h07: result=b^c;
   6'h08: result=b << c[4:0];
   6'h09: result=b >> c[4:0];
   6'h12: result=a-32'd1;
   default: result=32'b0;
  endcase
  zero=(result==0);
 end
endmodule
`default_nettype wire
