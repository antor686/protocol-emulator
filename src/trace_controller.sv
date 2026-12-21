`default_nettype none
module trace_controller #(parameter DEPTH=64)(input logic clk,input logic rst_n,input logic enable,input logic arm,input logic software_trigger,input logic [23:0] trigger_mask,input logic [23:0] gpio_state,input logic [23:0] gpio_rise,gpio_fall,input logic [31:0] timestamp,output logic [31:0] read_data,input logic [5:0] read_addr,output logic [6:0] count,output logic full,overflow);
 logic [31:0] mem[0:DEPTH-1]; logic active; logic [5:0] wrptr; logic trig;
 assign trig=software_trigger|(|(gpio_rise&trigger_mask))|(|(gpio_fall&trigger_mask));
 always_ff @(posedge clk or negedge rst_n) begin
  if(!rst_n) begin active<=0;wrptr<=0;count<=0;full<=0;overflow<=0;end
  else begin
   if(arm) begin active<=1;wrptr<=0;count<=0;full<=0;overflow<=0;end
   if(enable && active && trig) begin
    if(count<DEPTH) begin mem[wrptr]<={timestamp[7:0],gpio_state[22:0],(|gpio_fall)};wrptr<=wrptr+1'b1;count<=count+1'b1;if(count==DEPTH-1) begin full<=1;overflow<=1;active<=0;end end
    else begin overflow<=1;active<=0;end
   end
  end
 end
 assign read_data=mem[read_addr];
endmodule
`default_nettype wire
