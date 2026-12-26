`default_nettype none
module host_spi_interface(input logic clk,input logic rst_n,input logic cs_n,input logic sclk,input logic mosi,output logic miso,output logic cmd_valid,output logic [7:0] command,address,length,output logic word_valid,output logic [7:0] word_index,output logic [31:0] word_data,input logic [31:0] read_word);
 logic sclk_meta,sclk_sync,sclk_d,cs_meta,cs_sync,mosi_meta,mosi_sync;logic [2:0] bit_count;logic [7:0] rx_byte,tx_byte;logic [1:0] header_count;logic [9:0] payload_count;logic [1:0] byte_in_word;logic [31:0] payload_word;logic [31:0] response_shift;logic [7:0] response_byte;logic active;logic [1:0] read_delay;
 wire rise=sclk_sync & ~sclk_d;
 always_ff @(posedge clk or negedge rst_n) begin
  if(!rst_n) begin sclk_meta<=0;sclk_sync<=0;sclk_d<=0;cs_meta<=1;cs_sync<=1;mosi_meta<=0;mosi_sync<=0;bit_count<=0;rx_byte<=0;tx_byte<=0;header_count<=0;payload_count<=0;byte_in_word<=0;payload_word<=0;cmd_valid<=0;command<=0;address<=0;length<=0;word_valid<=0;word_index<=0;word_data<=0;miso<=0;response_shift<=0;response_byte<=0;active<=0;read_delay<=0;end
  else begin
   sclk_meta<=sclk;sclk_sync<=sclk_meta;sclk_d<=sclk_sync;cs_meta<=cs_n;cs_sync<=cs_meta;mosi_meta<=mosi;mosi_sync<=mosi_meta;cmd_valid<=0;word_valid<=0;
   if(cs_sync) begin read_delay<=0;bit_count<=0;header_count<=0;payload_count<=0;byte_in_word<=0;active<=0;miso<=0;end
   else begin
    active<=1;
    if(rise) begin
     rx_byte<={rx_byte[6:0],mosi_sync};bit_count<=bit_count+1'b1;
     if(bit_count==7) begin
      bit_count<=0;
      if(header_count==0) begin command<={rx_byte[6:0],mosi_sync};header_count<=1;end
      else if(header_count==1) begin address<={rx_byte[6:0],mosi_sync};header_count<=2;end
      else if(header_count==2) begin length<={rx_byte[6:0],mosi_sync};header_count<=3;cmd_valid<=1;if(command<8'h01 || command>8'h09) response_shift<=32'hBAD0_0003;end
      else begin
       if((command==8'h01 || command==8'h03 || command==8'h05 || command==8'h07) && payload_count < ({2'b00,length} << 2)) begin
        payload_word[byte_in_word*8 +: 8]<={rx_byte[6:0],mosi_sync};
        if(byte_in_word==3) begin word_valid<=1;word_data<={rx_byte[6:0],mosi_sync,payload_word[23:0]};word_index<=payload_count[9:2];byte_in_word<=0;end else byte_in_word<=byte_in_word+1'b1;
       end
       if(payload_count!=10'h3ff) payload_count<=payload_count+1'b1;
      end
     end
    end
    if(~sclk_sync && sclk_d) begin miso<=response_shift[31];response_shift<={response_shift[30:0],1'b0};end
    if(cmd_valid && (command==8'h02 || command==8'h04 || command==8'h06 || command==8'h08 || command==8'h09)) read_delay<=2;
    else if(read_delay==2) read_delay<=1;
    else if(read_delay==1) begin response_shift<=read_word;read_delay<=0;end
   end
  end
 end
endmodule
`default_nettype wire
