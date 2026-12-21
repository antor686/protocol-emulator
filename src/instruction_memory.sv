`default_nettype none
module instruction_memory #(parameter DEPTH=256, ADDR_WIDTH=8)(input logic clk,input logic rst_n,input logic read_enable_a,input logic [ADDR_WIDTH-1:0] read_addr_a,output logic [31:0] read_data_a,input logic read_enable_b,input logic [ADDR_WIDTH-1:0] read_addr_b,output logic [31:0] read_data_b,input logic write_enable,input logic [ADDR_WIDTH-1:0] write_addr,input logic [31:0] write_data);
 logic [31:0] mem[0:DEPTH-1];
 always_ff @(posedge clk) begin
  if(write_enable) mem[write_addr]<=write_data;
  if(read_enable_a) read_data_a<=mem[read_addr_a];
  if(read_enable_b) read_data_b<=mem[read_addr_b];
 end
endmodule
`default_nettype wire
