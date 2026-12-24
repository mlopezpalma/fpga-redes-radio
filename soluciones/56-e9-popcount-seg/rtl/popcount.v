// Popcount de N bits (N potencia de 2) como árbol de sumadores: dos
// popcount de N/2 y un sumador de log2(N) bits. Profundidad log2(N).
module popcount #(
  parameter N = 16,              // bits de entrada
  parameter W = 5                // bits de salida: log2(N) + 1
) (
  input  wire [N-1:0] x,
  output wire [W-1:0] c
);
  generate
    if (N == 1) begin : hoja
      assign c = x;
    end else begin : rama
      wire [W-2:0] ci, cd;
      popcount #(.N(N/2), .W(W-1)) izq (.x(x[N/2-1:0]), .c(ci));
      popcount #(.N(N/2), .W(W-1)) der (.x(x[N-1:N/2]), .c(cd));
      assign c = ci + cd;          // el sumador de este nivel
    end
  endgenerate
endmodule
