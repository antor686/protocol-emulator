`default_nettype none
module fifo_sync #(parameter WIDTH=32, DEPTH=16, ADDR_WIDTH=4)(input logic clk,input logic rst_n,input logic wr_en,input logic [WIDTH-1:0] wr_data,input logic rd_en,output wire [WIDTH-1:0] rd_data,output logic full,empty,output logic [$clog2(DEPTH+1)-1:0] occupancy,output logic overflow,underflow,input logic clear_errors);
 logic [WIDTH-1:0] mem[0:DEPTH-1]; logic [ADDR_WIDTH-1:0] wptr,rptr; logic do_write,do_read;
 assign full=(occupancy==DEPTH); assign empty=(occupancy==0); assign rd_data=(empty && wr_en) ? wr_data : mem[rptr];
 assign do_read=rd_en && (!empty || wr_en); assign do_write=wr_en && (!full || do_read);
 always_ff @(posedge clk or negedge rst_n) begin
  if(!rst_n) begin wptr<=0;rptr<=0;occupancy<=0;overflow<=0;underflow<=0;end
  else begin
   if(clear_errors) begin overflow<=0;underflow<=0;end
   if(wr_en && full && !rd_en) overflow<=1;
   if(rd_en && empty && !wr_en) underflow<=1;
   if(do_write) begin mem[wptr]<=wr_data;wptr<=wptr+1'b1;end
   if(do_read) begin rptr<=rptr+1'b1;end
   case({do_write,do_read}) 2'b10: occupancy<=occupancy+1'b1; 2'b01: occupancy<=occupancy-1'b1; default: occupancy<=occupancy; endcase
  end
 end
endmodule
`default_nettype wire
