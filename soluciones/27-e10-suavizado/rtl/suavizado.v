// Filtro de un polo para sensores, sin multiplicadores:
//   y[n] = y[n-1] + 2^-K (x[n] - y[n-1]),  polo en a = 1 - 2^-K
// El estado s guarda y con K bits más: s = y·2^K. La salida se redondea.
module suavizado #(
  parameter W = 16,                     // bits de x e y
  parameter K = 4                       // constante de tiempo ≈ 2^K muestras
) (
  input  wire                clk,
  input  wire                rst,
  input  wire                val_ent,
  input  wire signed [W-1:0] x,
  output reg                 val_sal,
  output reg  signed [W-1:0] y
);
  reg  signed [W+K-1:0] s;              // y con K bits fraccionarios
  // s + x - s/2^K: un sumador y un restador; el desplazamiento es cableado
  wire signed [W+K-1:0] sn = s + x - (s >>> K);
  wire signed [W+K:0]   r  = sn + (1 << (K - 1));   // redondeo de y
  always @(posedge clk) begin
    if (rst) begin
      s <= 0;  y <= 0;
    end else if (val_ent) begin
      s <= sn;
      y <= r[W+K-1:K];
    end
    val_sal <= rst ? 1'b0 : val_ent;
  end
endmodule
