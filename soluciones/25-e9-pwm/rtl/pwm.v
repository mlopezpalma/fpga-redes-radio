// DAC por PWM de W bits (solución del ejercicio 9 del capítulo 25).
// Un contador de W bits; al pasar por cero toma x + 2^(W-1) como
// ciclo de trabajo d; y = 1 mientras la cuenta sea menor que d.
module pwm #(
  parameter W = 8
) (
  input  wire                clk,
  input  wire                rst,
  input  wire signed [W-1:0] x,
  output reg                 y = 0
);
  reg [W-1:0] c = 0, d = 0;
  always @(posedge clk) begin
    if (rst) begin
      c <= 0;
      d <= 0;
      y <= 0;
    end else begin
      c <= c + 1;
      if (c == 0)
        d <= {~x[W-1], x[W-2:0]};     // x + 2^(W-1), sin signo
      y <= (c < d);
    end
  end
endmodule
