`default_nettype none
module reset_controller(input logic clk, input logic rst_n, output logic reset_n);
    logic [1:0] sync_ff;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) sync_ff <= 2'b00;
        else sync_ff <= {sync_ff[0],1'b1};
    end
    assign reset_n = sync_ff[1];
endmodule
`default_nettype wire
