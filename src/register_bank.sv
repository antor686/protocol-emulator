`default_nettype none
module register_bank(input logic clk,input logic rst_n,input logic [2:0] read_addr_a,read_addr_b,output logic [31:0] read_data_a,read_data_b,input logic write_enable,input logic [2:0] write_addr,input logic [31:0] write_data);
 logic [31:0] regs[0:7]; integer i;
 always_ff @(posedge clk or negedge rst_n) begin
  if(!rst_n) for(i=0;i<8;i=i+1) regs[i]<=0;
  else if(write_enable) regs[write_addr]<=write_data;
 end
 always_comb begin read_data_a=regs[read_addr_a]; read_data_b=regs[read_addr_b]; end
endmodule
`default_nettype wire
