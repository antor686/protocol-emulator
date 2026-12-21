`default_nettype none
module formal_properties (
    input logic clk,
    input logic rst_n,
    input logic engine0_running,
    input logic engine1_running,
    input logic [23:0] engine0_gpio_oe,
    input logic [23:0] engine1_gpio_oe,
    input logic [4:0] tx0_occupancy,
    input logic [4:0] rx0_occupancy,
    input logic [4:0] tx1_occupancy,
    input logic [4:0] rx1_occupancy,
    input logic host_imem_write
);
`ifdef FORMAL
    default clocking cb @(posedge clk); endclocking
    default disable iff (!rst_n);
    assert property ((engine0_gpio_oe & engine1_gpio_oe) == 24'b0);
    assert property (tx0_occupancy <= 5'd16);
    assert property (rx0_occupancy <= 5'd16);
    assert property (tx1_occupancy <= 5'd16);
    assert property (rx1_occupancy <= 5'd16);
    assert property (host_imem_write |-> (!engine0_running && !engine1_running));
`endif
endmodule
`default_nettype wire
