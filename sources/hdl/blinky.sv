// Toggles `led_o` at BlinkHz. Minimal example of an HDL source managed by Hog.
module blinky #(
  parameter int unsigned ClkHz   = 100_000_000,
  parameter int unsigned BlinkHz = 1
) (
  input  logic clk_i,
  input  logic rst_ni,
  output logic led_o
);

  localparam int unsigned HalfPeriod = ClkHz / (2 * BlinkHz);
  localparam int unsigned CountWidth = $clog2(HalfPeriod);

  logic [CountWidth-1:0] count_d, count_q;
  logic                  led_d, led_q;

  always_comb begin
    count_d = count_q + 1'b1;
    led_d   = led_q;
    if (count_q == CountWidth'(HalfPeriod - 1)) begin
      count_d = '0;
      led_d   = ~led_q;
    end
  end

  always_ff @(posedge clk_i or negedge rst_ni) begin
    if (!rst_ni) begin
      count_q <= '0;
      led_q   <= 1'b0;
    end else begin
      count_q <= count_d;
      led_q   <= led_d;
    end
  end

  assign led_o = led_q;

endmodule
