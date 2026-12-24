// Control automático de ganancia: y = sat(x·g / 2^GF) y la ganancia sigue
// g[n+1] = g[n] + μ·(REF − |y[n]|), con μ = 2^-(GF+S).
module agc #(
  parameter W   = 12,    // bits de la entrada y de la salida
  parameter GW  = 16,    // bits de la ganancia (sin signo)
  parameter GF  = 8,     // fracción de g: 2^GF es ganancia 1
  parameter S   = 6,     // fracción extra del acumulador
  parameter REF = 512    // objetivo de la media de |y|
) (
  input  wire                clk,
  input  wire                rst,
  input  wire signed [W-1:0] ent,
  output reg  signed [W-1:0] sal,
  output wire [GW-1:0]       gan
);
  localparam LIM = (1 << (W - 1)) - 1;
  localparam AB  = GW + S;                 // bits del acumulador
  reg  [AB-1:0]           acc;
  reg  signed [W+GW:0]    p;
  assign gan = acc[AB-1:S];

  wire signed [W+GW-GF:0] q = p >>> GF;    // x·g / 2^GF
  wire [W-1:0]            mag = sal[W-1] ? -sal : sal;
  wire signed [AB+1:0]    suma = $signed({2'b00, acc}) + REF - $signed({1'b0, mag});

  always @(posedge clk) begin
    if (rst) begin
      acc <= 1 << (GF + S);                // ganancia 1
      p <= 0;  sal <= 0;
    end else begin
      p   <= ent * $signed({1'b0, gan});   // un DSP
      sal <= q > LIM ? LIM : q < -LIM ? -LIM : q[W-1:0];   // satura
      acc <= suma < 0 ? 0 : suma > (1 << AB) - 1 ? (1 << AB) - 1 : suma[AB-1:0];
    end
  end
endmodule
