`default_nettype none
module timing_unit(input logic clk,input logic rst_n,input logic tick,input logic delay_start,input logic [31:0] delay_cycles,output logic delay_busy,output logic [31:0] cycle_count);
 logic [31:0] remaining;
 always_ff @(posedge clk or negedge rst_n) begin
  if(!rst_n) begin cycle_count<=0;remaining<=0;delay_busy<=0;end
  else begin
   if(tick) cycle_count<=cycle_count+1'b1;
   if(delay_start) begin remaining<=(delay_cycles==0)?32'd0:delay_cycles; delay_busy<=(delay_cycles!=0); end
   else if(delay_busy) begin if(remaining<=1) begin remaining<=0;delay_busy<=0;end else remaining<=remaining-1'b1; end
  end
 end
endmodule
`default_nettype wire
