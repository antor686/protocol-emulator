`default_nettype none
module interrupt_controller(input logic clk,input logic rst_n,input logic [9:0] event_pulse,input logic enable_write,input logic [9:0] enable_wdata,input logic pending_w1c,input logic [9:0] pending_wdata,output logic [9:0] enable, pending,output logic irq);
 always_ff @(posedge clk or negedge rst_n) begin
  if(!rst_n) begin enable<=0;pending<=0;end
  else begin if(enable_write) enable<=enable_wdata;pending<=pending|event_pulse;if(pending_w1c) pending<= (pending|event_pulse)&~pending_wdata;end
 end
 assign irq=|(enable&pending);
endmodule
`default_nettype wire
