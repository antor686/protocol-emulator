`default_nettype none
module gpio_controller #(parameter LOGICAL_PINS=24, PHYSICAL_PINS=12)(input logic clk,input logic rst_n,input logic [PHYSICAL_PINS-1:0] physical_in,output logic [PHYSICAL_PINS-1:0] physical_out,physical_oe,input logic [LOGICAL_PINS-1:0] engine0_out,engine0_oe,engine1_out,engine1_oe,output logic [LOGICAL_PINS-1:0] logical_in,input logic [LOGICAL_PINS*4-1:0] pin_map,input logic [LOGICAL_PINS-1:0] owner_engine1,input logic [LOGICAL_PINS-1:0] invert_in,invert_out,output logic ownership_fault,output logic [LOGICAL_PINS-1:0] rising_edge,falling_edge);
 logic [LOGICAL_PINS-1:0] sampled,prev;logic [PHYSICAL_PINS-1:0] sync_meta,sync_data; integer i; logic [3:0] idx_c;
 always_ff @(posedge clk or negedge rst_n) begin
  if(!rst_n) begin sampled<=0;prev<=0;sync_meta<=0;sync_data<=0;rising_edge<=0;falling_edge<=0;ownership_fault<=0;end
  else begin
   sync_meta<=physical_in;sync_data<=sync_meta;prev<=sampled; rising_edge<=sampled & ~prev; falling_edge<=~sampled & prev;
   for(i=0;i<LOGICAL_PINS;i=i+1) begin
    if (pin_map[i*4 +: 4] < PHYSICAL_PINS) sampled[i] <= sync_data[pin_map[i*4 +: 4]] ^ invert_in[i];
    else sampled[i] <= 1'b0;
   end
   if((|(engine0_oe & engine1_oe)) || (|(engine0_oe & owner_engine1)) || (|(engine1_oe & ~owner_engine1))) ownership_fault<=1;
  end
 end
 always_comb begin
  logical_in=sampled;physical_out='0;physical_oe='0;
  for(integer j=0;j<LOGICAL_PINS;j=j+1) begin
   idx_c = pin_map[j*4 +: 4];
   if(idx_c<PHYSICAL_PINS) begin
    if(owner_engine1[j]) begin physical_out[idx_c]=engine1_out[j]^invert_out[j];physical_oe[idx_c]=engine1_oe[j];end
    else begin physical_out[idx_c]=engine0_out[j]^invert_out[j];physical_oe[idx_c]=engine0_oe[j];end
   end
  end
 end
endmodule
`default_nettype wire
