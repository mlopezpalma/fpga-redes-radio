// Producto en coma fija Q(W-F).F: lo mismo que producto_q.vhd, pero el
// redondeo al par y la saturación se escriben a mano.
module producto_q #(
  parameter W = 16,  // bits de a, b e y (con signo)
  parameter F = 15   // bits fraccionarios
) (
  input  wire                clk,
  input  wire                rst,
  input  wire signed [W-1:0] a,
  input  wire signed [W-1:0] b,
  output reg  signed [W-1:0] y
);
  // etapa 1: producto exacto de 2W bits, con 2F fraccionarios (un DSP)
  reg signed [2*W-1:0] p;
  always @(posedge clk)
    p <= rst ? 0 : a * b;

  // etapa 2: redondeo al par al quitar F bits: suma 2^(F-1) - 1 más el
  // bit que se queda; con empate exacto solo sube si ese bit es 1
  wire signed [2*W:0] mitad = (1 <<< (F - 1)) - 1 + p[F];
  wire signed [2*W:0] r = p + mitad;
  wire signed [2*W-F:0] q = r >>> F;
  localparam signed [W-1:0] MAX = {1'b0, {(W-1){1'b1}}};
  localparam signed [W-1:0] MIN = {1'b1, {(W-1){1'b0}}};
  always @(posedge clk)
    if (rst)
      y <= 0;
    else if (q > MAX)        // saturación
      y <= MAX;
    else if (q < MIN)
      y <= MIN;
    else
      y <= q[W-1:0];
endmodule
