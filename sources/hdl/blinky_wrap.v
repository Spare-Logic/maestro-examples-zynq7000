// Plain-Verilog shell around blinky.sv: Vivado module references reject a SystemVerilog top file.
module blinky_wrap #(
  parameter integer ClkHz   = 100_000_000,
  parameter integer BlinkHz = 1
) (
  // FREQ_HZ is left out on purpose: the BD propagates it from FCLK_CLK0.
  (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 clk_i CLK" *)
  (* X_INTERFACE_PARAMETER = "ASSOCIATED_RESET rst_ni" *)
  input  wire clk_i,
  (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 rst_ni RST" *)
  (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_LOW" *)
  input  wire rst_ni,
  output wire led_o
);

  blinky #(
    .ClkHz  (ClkHz),
    .BlinkHz(BlinkHz)
  ) u_blinky (
    .clk_i (clk_i),
    .rst_ni(rst_ni),
    .led_o (led_o)
  );

endmodule
