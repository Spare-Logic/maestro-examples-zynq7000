`timescale 1ns / 1ps

module tb_blinky #(
  parameter integer CLOCK_HZ = 10,
  parameter integer BLINK_HZ = 1
) (
  input  wire clk_i,
  input  wire rst_ni,
  output wire led_o
);

  blinky #(
    .CLOCK_HZ(CLOCK_HZ),
    .BLINK_HZ(BLINK_HZ)
  ) dut (
    .clk_i (clk_i),
    .rst_ni(rst_ni),
    .led_o (led_o)
  );

endmodule
