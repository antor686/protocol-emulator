`default_nettype none
module register_file(input logic clk,input logic rst_n,input logic wr_en,input logic [7:0] addr,input logic [31:0] wr_data,output logic [31:0] rd_data,input logic [31:0] engine0_status,engine1_status,input logic [7:0] engine0_pc,engine1_pc,input logic [31:0] engine0_cycles,engine1_cycles,input logic [31:0] gpio_input,gpio_output,gpio_oe,input logic [31:0] global_status,input logic [9:0] interrupt_pending_status,input logic [31:0] trace_status,input logic [31:0] tx_status,rx_status,tx1_status,rx1_status,output logic [31:0] global_control,interrupt_enable,interrupt_pending_wdata,gpio_ownership,gpio_map_config,gpio_output_reg,gpio_oe_reg,trace_control,gpio_input_invert,gpio_output_invert,engine0_control,engine1_control,engine0_pc_write,engine1_pc_write,output logic reg_write_pulse,output logic [7:0] reg_write_addr,output logic [31:0] reg_write_data,output logic pending_clear);
 logic [31:0] regs[0:31]; integer i;
 always_ff @(posedge clk or negedge rst_n) begin
  if(!rst_n) begin for(i=0;i<32;i=i+1) regs[i]<=0; end
  else if(wr_en && addr<32) regs[addr[4:0]]<=wr_data;
 end
 always_comb begin
  global_control=regs[5'h02];interrupt_enable=regs[5'h04];interrupt_pending_wdata=regs[5'h05];gpio_ownership=regs[5'h06];gpio_map_config=regs[5'h07];gpio_output_reg=regs[5'h09];gpio_oe_reg=regs[5'h0a];trace_control=regs[5'h0b];gpio_input_invert=regs[5'h0d];gpio_output_invert=regs[5'h0e];engine0_control=regs[5'h10];engine0_pc_write=regs[5'h12];engine1_control=regs[5'h18];engine1_pc_write=regs[5'h1a];
  reg_write_pulse=wr_en;reg_write_addr=addr;reg_write_data=wr_data;pending_clear=wr_en&&(addr==8'h05);
  case(addr)
   8'h00:rd_data=32'h50454d55;8'h01:rd_data=32'h00010000;8'h02:rd_data=global_control;8'h03:rd_data=global_status;8'h04:rd_data=interrupt_enable;8'h05:rd_data={22'b0,interrupt_pending_status};8'h06:rd_data=gpio_ownership;8'h07:rd_data=gpio_map_config;8'h08:rd_data=gpio_input;8'h09:rd_data=gpio_output;8'h0a:rd_data=gpio_oe;8'h0b:rd_data=trace_control;8'h0c:rd_data=trace_status;8'h0d:rd_data=gpio_input_invert;8'h0e:rd_data=gpio_output_invert;
   8'h10:rd_data=engine0_control;8'h11:rd_data=engine0_status;8'h12:rd_data={24'b0,engine0_pc};8'h13:rd_data=engine0_cycles;8'h14:rd_data=tx_status;8'h15:rd_data=rx_status;
   8'h18:rd_data=engine1_control;8'h19:rd_data=engine1_status;8'h1a:rd_data={24'b0,engine1_pc};8'h1b:rd_data=engine1_cycles;8'h1c:rd_data=tx1_status;8'h1d:rd_data=rx1_status;default:rd_data=32'hBAD0_0001;
  endcase
 end
endmodule
`default_nettype wire
