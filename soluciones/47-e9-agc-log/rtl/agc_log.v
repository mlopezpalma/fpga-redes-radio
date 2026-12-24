// AGC multiplicativo (ejercicio 42.9): la corrección es g·(REF − |y|),
// así que el lazo tiene la misma constante de tiempo a cualquier nivel.
module agc_log #(
  parameter W = 12, GW = 16, GF = 8,
  parameter SL  = 15,    // μ = 2^-SL
  parameter REF = 512
) (
  input  wire                clk,
  input  wire                rst,
  input  wire signed [W-1:0] ent,
  output reg  signed [W-1:0] sal,
  output wire [GW-1:0]       gan
);
  localparam LIM = (1 << (W - 1)) - 1;
  localparam AB  = GW + SL;
  reg  [AB-1:0]           acc;
  reg  signed [W+GW:0]    p;
  assign gan = acc[AB-1:SL];

  wire signed [W+GW-GF:0] q = p >>> GF;
  wire [W-1:0]            mag = sal[W-1] ? -sal : sal;
  wire signed [W:0]       err = REF - $signed({1'b0, mag});
  wire signed [GW+W+1:0]  cor = $signed({1'b0, gan}) * err;    // segundo DSP
  wire signed [AB+1:0]    suma = $signed({2'b00, acc}) + cor;

  always @(posedge clk) begin
    if (rst) begin
      acc <= 1 << (GF + SL);
      p <= 0;  sal <= 0;
    end else begin
      p   <= ent * $signed({1'b0, gan});
      sal <= q > LIM ? LIM : q < -LIM ? -LIM : q[W-1:0];
      acc <= suma < (1 << SL) ? (1 << SL)
           : suma > (1 << AB) - 1 ? (1 << AB) - 1 : suma[AB-1:0];
    end
  end
endmodule
