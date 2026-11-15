`timescale 1ns / 1ps

module tb_blinky #(
    parameter ClkHz   = 10,
    parameter BlinkHz = 1
) (
    input  wire clk_i,
    input  wire rst_ni,
    output wire led_o
);

    blinky #(
        .ClkHz  (ClkHz),
        .BlinkHz(BlinkHz)
    ) dut (
        .clk_i (clk_i),
        .rst_ni(rst_ni),
        .led_o (led_o)
    );

endmodule
