`default_nettype none
module protocol_emulator_top(input wire [7:0] ui_in,output wire [7:0] uo_out,input wire [7:0] uio_in,output wire [7:0] uio_out,output wire [7:0] uio_oe,input wire ena,input wire clk,input wire rst_n);
 logic reset_n;logic engine0_reset_n,engine1_reset_n; reset_controller rc(clk,rst_n,reset_n);
 logic host_miso,host_cmd_valid,host_word_valid;logic [7:0] host_cmd,host_addr,host_len,host_word_index;logic [31:0] host_word_data,host_read_word;
 host_spi_interface host(.clk(clk),.rst_n(reset_n),.cs_n(uio_in[0]),.sclk(uio_in[1]),.mosi(uio_in[2]),.miso(host_miso),.cmd_valid(host_cmd_valid),.command(host_cmd),.address(host_addr),.length(host_len),.word_valid(host_word_valid),.word_index(host_word_index),.word_data(host_word_data),.read_word(host_read_word));
 logic [7:0] pc0,pc1,imem_addr0,imem_addr1,mem_addr0;logic imem_re0,imem_re1,mem_re0;logic imem_grant0,imem_grant1,imem_read_grant,arb_turn;logic [31:0] instr0,instr1;logic [31:0] mem_read0,mem_read1;logic imem_we;logic [7:0] imem_waddr;logic [31:0] imem_wdata;
 logic run0,run1,halt0,halt1,fault0,fault1,to0,to1,irq0,irq1;logic [23:0] go0,ge0,go1,ge1,gin;logic push0,push1,pop0,pop1;logic [31:0] pushdata0,pushdata1,txdata0,txdata1;logic fullrx0,fullrx1,emptytx0,emptytx1;logic [31:0] cycles0,cycles1;
 logic [31:0] tx0_status,rx0_status,tx1_status,rx1_status;logic clear_fifo_errors;logic [31:0] tx0_data,tx1_data,rx0_data,rx1_data;logic tx0_full,tx0_empty,rx0_full,rx0_empty,tx1_full,tx1_empty,rx1_full,rx1_empty;logic [4:0] tx0_count,rx0_count,tx1_count,rx1_count;logic ovtx0,untx0,ovrx0,unrx0,ovtx1,untx1,ovrx1,unrx1;
 logic [23:0] gpio_out0,gpio_oe0,gpio_out1,gpio_oe1,formal_drive0,formal_drive1;logic [11:0] phys_out,phys_oe;logic [23:0] gpio_rise,gpio_fall;logic gpio_fault;
 logic [7:0] host_reg_addr;logic host_reg_write;logic host_fifo_read_d;logic [31:0] gpio_invert_reg,gpio_outinvert_reg;logic host_error;logic host_reg_writable;logic [31:0] rdata,global_control,int_enable,int_pending_wdata,ownership,mapcfg,gpio_outreg,gpio_oereg,trace_ctrl,e0ctrl,e1ctrl,e0pcw,e1pcw;logic reg_wr,pending_clear;logic [7:0] reg_wr_addr;logic [31:0] reg_wr_data;logic [9:0] events,pending;logic start0_d,start1_d,run0_d,run1_d;logic [1:0] eng_reset_pulse;logic [1:0] halt_events;logic irq;logic [9:0] int_en;logic [31:0] global_status;logic [31:0] trace_read;logic [6:0] trace_count;logic trace_full,trace_overflow;
 assign instr0=mem_read0;assign instr1=mem_read0;
 always_ff @(posedge clk or negedge reset_n) begin if(!reset_n) begin start0_d<=0;start1_d<=0;run0_d<=0;run1_d<=0;host_fifo_read_d<=0;end else begin start0_d<=e0ctrl[0];start1_d<=e1ctrl[0];run0_d<=run0;run1_d<=run1;host_fifo_read_d<=host_cmd_valid && host_cmd==8'h06;end end
 assign halt_events={run1_d && !run1,run0_d && !run0};
 assign imem_we=host_word_valid && host_cmd==8'h03 && !run0 && !run1 && (({1'b0,host_addr}+{1'b0,host_word_index})<9'd256);assign imem_waddr=host_addr+host_word_index;assign imem_wdata=host_word_data;
 // One physical SRAM read port is shared by both engines. Round-robin
 // arbitration grants at most one fetch per cycle; the losing engine remains
 // in S_FETCH until its request is granted. Host instruction reads are only
 // admitted while both engines are stopped. Writes are broadcast into SRAM.
 logic host_imem_read;
 logic [7:0] imem_selected_addr;
 assign host_imem_read = host_cmd_valid && (host_cmd == 8'h04) && !run0 && !run1;
 always_comb begin
   imem_grant0 = 1'b0;
   imem_grant1 = 1'b0;
   imem_read_grant = 1'b0;
   imem_selected_addr = 8'd0;
   if (imem_re0 && imem_re1) begin
     if (!arb_turn) begin imem_grant0=1'b1; imem_selected_addr=imem_addr0; end
     else begin imem_grant1=1'b1; imem_selected_addr=imem_addr1; end
     imem_read_grant=1'b1;
   end else if (imem_re0) begin
     imem_grant0=1'b1; imem_selected_addr=imem_addr0; imem_read_grant=1'b1;
   end else if (imem_re1) begin
     imem_grant1=1'b1; imem_selected_addr=imem_addr1; imem_read_grant=1'b1;
   end else if (host_imem_read) begin
     imem_selected_addr=host_addr; imem_read_grant=1'b1;
   end
 end
 always_ff @(posedge clk or negedge reset_n) begin
   if (!reset_n) arb_turn <= 1'b0;
   else if (imem_re0 && imem_re1 && imem_read_grant) arb_turn <= ~arb_turn;
 end
 assign mem_re0=imem_read_grant;
 assign mem_addr0=imem_selected_addr;
 instruction_memory imem(.clk(clk),.rst_n(reset_n),.read_enable(mem_re0),.read_addr(mem_addr0),
   .read_data(mem_read0),.write_enable(imem_we),.write_addr(imem_waddr),.write_data(imem_wdata));
 assign engine0_reset_n=reset_n && !(host_word_valid && host_cmd==8'h07 && host_addr[0]==0 && host_word_data[2]);
 assign engine1_reset_n=reset_n && !(host_word_valid && host_cmd==8'h07 && host_addr[0]==1 && host_word_data[2]);
 execution_engine #(.ENGINE_ID(0)) e0(.clk(clk),.rst_n(engine0_reset_n),.start(e0ctrl[0] & ~start0_d),.stop(e0ctrl[1]),.start_pc(e0pcw[7:0]),.instruction(instr0),.imem_grant(imem_grant0),.gpio_in(gin),.imem_addr(imem_addr0),.imem_read(imem_re0),.gpio_out(gpio_out0),.gpio_oe(gpio_oe0),.rx_push(push0),.rx_push_data(pushdata0),.rx_full(rx0_full),.tx_empty(tx0_empty),.tx_data(tx0_data),.tx_pop(pop0),.halted(halt0),.running(run0),.fault(fault0),.timeout_flag(to0),.irq_event(irq0),.pc(pc0),.cycle_count(cycles0));
 execution_engine #(.ENGINE_ID(1)) e1(.clk(clk),.rst_n(engine1_reset_n),.start(e1ctrl[0] & ~start1_d),.stop(e1ctrl[1]),.start_pc(e1pcw[7:0]),.instruction(instr1),.imem_grant(imem_grant1),.gpio_in(gin),.imem_addr(imem_addr1),.imem_read(imem_re1),.gpio_out(gpio_out1),.gpio_oe(gpio_oe1),.rx_push(push1),.rx_push_data(pushdata1),.rx_full(rx1_full),.tx_empty(tx1_empty),.tx_data(tx1_data),.tx_pop(pop1),.halted(halt1),.running(run1),.fault(fault1),.timeout_flag(to1),.irq_event(irq1),.pc(pc1),.cycle_count(cycles1));
 fifo_sync txfifo0(clk,reset_n,host_word_valid&&host_cmd==8'h05&&host_addr[0]==0,host_word_data,pop0,tx0_data,tx0_full,tx0_empty,tx0_count,ovtx0,untx0,clear_fifo_errors);
 fifo_sync rxfifo0(clk,reset_n,push0,pushdata0,host_fifo_read_d&&host_addr[0]==0,rx0_data,rx0_full,rx0_empty,rx0_count,ovrx0,unrx0,clear_fifo_errors);
 fifo_sync txfifo1(clk,reset_n,host_word_valid&&host_cmd==8'h05&&host_addr[0]==1,host_word_data,pop1,tx1_data,tx1_full,tx1_empty,tx1_count,ovtx1,untx1,clear_fifo_errors);
 fifo_sync rxfifo1(clk,reset_n,push1,pushdata1,host_fifo_read_d&&host_addr[0]==1,rx1_data,rx1_full,rx1_empty,rx1_count,ovrx1,unrx1,clear_fifo_errors);
 assign tx0_status={23'b0,ovtx0,untx0,tx0_full,tx0_empty,tx0_count};assign rx0_status={23'b0,ovrx0,unrx0,rx0_full,rx0_empty,rx0_count};assign tx1_status={23'b0,ovtx1,untx1,tx1_full,tx1_empty,tx1_count};assign rx1_status={23'b0,ovrx1,unrx1,rx1_full,rx1_empty,rx1_count};
 assign fullrx0=rx0_full;assign fullrx1=rx1_full;assign emptytx0=tx0_empty;assign emptytx1=tx1_empty;
 logic [95:0] pinmap;logic [23:0] owner;logic [23:0] inv_in,inv_out;logic [11:0] physical_in;assign physical_in={uio_in[7:4],ui_in};
 always_comb begin for(integer x=0;x<24;x=x+1) pinmap[x*4+:4]=(x<8)?x:(8+((x+mapcfg[1:0])%4));end
 gpio_controller gpio(clk,reset_n,physical_in,phys_out,phys_oe,(gpio_out0|gpio_outreg[23:0]),(gpio_oe0|gpio_oereg[23:0]),gpio_out1,gpio_oe1,gin,pinmap,owner,inv_in,inv_out,gpio_fault,gpio_rise,gpio_fall);
 assign owner=ownership[23:0];assign formal_drive0=gpio_oe0&~owner;assign formal_drive1=gpio_oe1&owner;assign inv_in=gpio_invert_reg[23:0];assign inv_out=gpio_outinvert_reg[23:0];
 assign global_status={25'b0,host_error,fault1,fault0,run1,run0,halt1,halt0};
 assign host_reg_addr=(host_cmd==8'h07)?((host_addr[0])?8'h18:8'h10):((host_cmd==8'h01)?(host_addr+host_word_index):host_addr);
 assign host_reg_writable=(host_reg_addr==8'h02)||(host_reg_addr==8'h04)||(host_reg_addr==8'h05)||(host_reg_addr==8'h06)||(host_reg_addr==8'h07)||(host_reg_addr==8'h09)||(host_reg_addr==8'h0a)||(host_reg_addr==8'h0b)||(host_reg_addr==8'h0d)||(host_reg_addr==8'h0e)||(host_reg_addr==8'h10)||(host_reg_addr==8'h12)||(host_reg_addr==8'h18)||(host_reg_addr==8'h1a);
 assign host_reg_write=host_word_valid&&((host_cmd==8'h07)||(host_cmd==8'h01&&(({1'b0,host_addr}+{1'b0,host_word_index})<9'd32)&&host_reg_writable));
 assign clear_fifo_errors=host_reg_write&&(host_reg_addr==8'h02)&&host_word_data[31];
 always_ff @(posedge clk or negedge reset_n) begin if(!reset_n) host_error<=1'b0;else if(host_reg_write&&host_reg_addr==8'h02&&host_word_data[30]) host_error<=1'b0;else if((host_word_valid&&host_cmd==8'h03&&(run0||run1||(({1'b0,host_addr}+{1'b0,host_word_index})>=9'd256)))||(host_word_valid&&host_cmd==8'h01&&(!(({1'b0,host_addr}+{1'b0,host_word_index})<9'd32)||!host_reg_writable))) host_error<=1'b1;end
 register_file regs(clk,reset_n,host_reg_write,host_reg_addr,host_word_data,rdata,{30'b0,fault0,run0},{30'b0,fault1,run1},pc0,pc1,cycles0,cycles1,{8'b0,gin},{8'b0,gpio_out0|gpio_out1|gpio_outreg[23:0]},{8'b0,gpio_oe0|gpio_oe1|gpio_oereg[23:0]},global_status,pending,{23'b0,trace_overflow,trace_full,trace_count},tx0_status,rx0_status,tx1_status,rx1_status,global_control,int_enable,int_pending_wdata,ownership,mapcfg,gpio_outreg,gpio_oereg,trace_ctrl,gpio_invert_reg,gpio_outinvert_reg,e0ctrl,e1ctrl,e0pcw,e1pcw,reg_wr,reg_wr_addr,reg_wr_data,pending_clear);
 assign host_read_word=(host_cmd==8'h04)?(run0?32'hBAD0_0002:mem_read0):(host_cmd==8'h06)?(host_addr[0]?rx1_data:rx0_data):(host_cmd==8'h08)?global_status:(host_cmd==8'h09)?trace_read:rdata;
 event_controller ev(clk,reset_n,gpio_rise,gpio_fall,halt_events,{(fault1|irq1),(fault0|irq0)},{(tx1_count>=8 || rx1_count>=8),(tx0_count>=8 || rx0_count>=8)},gpio_fault,to0|to1,trace_full,events);
 interrupt_controller ic(clk,reset_n,events,reg_wr&&(reg_wr_addr==8'h04),int_pending_wdata[9:0],pending_clear,int_pending_wdata[9:0],int_en,pending,irq);
 trace_controller trace(clk, reset_n, trace_ctrl[0], trace_ctrl[1], trace_ctrl[2], trace_ctrl[31:8], gin, gpio_rise, gpio_fall, cycles0, trace_read, ((host_cmd == 8'h09) ? host_addr[5:0] : trace_ctrl[7:2]), trace_count, trace_full, trace_overflow);
`ifdef FORMAL
 formal_properties checks(.clk(clk),.rst_n(reset_n),.engine0_running(run0),.engine1_running(run1),.engine0_gpio_oe(formal_drive0),.engine1_gpio_oe(formal_drive1),.tx0_occupancy(tx0_count),.rx0_occupancy(rx0_count),.tx1_occupancy(tx1_count),.rx1_occupancy(rx1_count),.host_imem_write(imem_we));
`endif
 assign uio_out=ena?{phys_out[11:8],host_miso,3'b000}:8'b0;assign uio_oe=ena?{phys_oe[11:8],~uio_in[0],3'b000}:8'b0;
 assign uo_out=ena?{1'b1,irq,trace_full,run1,run0,pc0[2:0]}:8'b0;
endmodule

module tt_um_antor686_protocol_emulator(
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);
    protocol_emulator_top core (
        .ui_in(ui_in), .uo_out(uo_out), .uio_in(uio_in),
        .uio_out(uio_out), .uio_oe(uio_oe), .ena(ena),
        .clk(clk), .rst_n(rst_n)
    );
endmodule
`default_nettype wire
