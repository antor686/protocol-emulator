`default_nettype none

module register_file (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [1:0] read_addr_a,
    input  wire [1:0] read_addr_b,
    output wire [7:0] read_data_a,
    output wire [7:0] read_data_b,
    input  wire       write_enable,
    input  wire [1:0] write_addr,
    input  wire [7:0] write_data
);
    reg [7:0] regs [0:3];

    assign read_data_a = regs[read_addr_a];
    assign read_data_b = regs[read_addr_b];

    integer i;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i = 0; i < 4; i = i + 1)
                regs[i] <= 8'h00;
        end else if (write_enable) begin
            regs[write_addr] <= write_data;
        end
    end
endmodule

`default_nettype wire
