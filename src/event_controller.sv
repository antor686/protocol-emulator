`default_nettype none
module event_controller(input logic clk,input logic rst_n,input logic [23:0] gpio_rise,gpio_fall,input logic [1:0] engine_halt,input logic [1:0] engine_fault,input logic [1:0] fifo_threshold,input logic gpio_ownership_fault,input logic timeout_event,input logic trace_full,output logic [9:0] event_pulse);
 always_ff @(posedge clk or negedge rst_n) begin
  if(!rst_n) event_pulse<=0;
  else begin
   event_pulse<=0;
   event_pulse[0]<=engine_halt[0]; event_pulse[1]<=engine_halt[1];
   event_pulse[2]<=fifo_threshold[0]; event_pulse[3]<=fifo_threshold[1];
   event_pulse[4]<=|gpio_rise; event_pulse[5]<=|gpio_fall;
   event_pulse[6]<=|engine_fault; event_pulse[7]<=gpio_ownership_fault;
   event_pulse[8]<=timeout_event; event_pulse[9]<=trace_full;
  end
 end
endmodule
`default_nettype wire
