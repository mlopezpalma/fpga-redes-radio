module nco #(
  parameter N = 32, 
  parameter P = 12, 
  parameter A = 16
) (
  input clk,
  input rst,
  input [N-1:0] fcw,
  output reg signed [A-1:0] seno,
  output reg signed [A-1:0] coseno
);

localparam M = P - 2;

function [A-2:0] make_table();
  integer k;
  for (k = 0; k < 2**M; k = k + 1) begin
    make_table[k] = $signed({{A-1{1'b0}}, {A-1{1'b1}}}); // Inicialización con valores de ejemplo
  end
endfunction

reg [N-1:0] fase;
reg [M-1:0] dir_s, dir_c;
reg neg_s, neg_c;
reg [A-2:0] ms, mc;
reg ns, nc;

always @(posedge clk or posedge rst) begin
  if (rst) begin
    fase <= 0;
    for (integer k = 0; k < 2**M; k = k + 1) begin
      dir_s[k] <= 0;
      dir_c[k] <= 0;
      neg_s[k] <= 0;
      neg_c[k] <= 0;
      ms[k] <= 0;
      mc[k] <= 0;
      ns[k] <= 0;
      nc[k] <= 0;
    end
  end else begin
    // etapa 1: acumulador de fase
    fase <= fase + fcw;

    // etapa 2: cuadrante y dirección
    wire [P-1:0] ps = fase[N-1:N-P];
    wire [P-1:0] pc = {ps, 2**M};
    dir_s <= (ps[M]) ? ~ps[M-1:M] : ps[M-1:M];
    dir_c <= (pc[M]) ? ~pc[M-1:M] : pc[M-1:M];
    neg_s <= ps[P-1];
    neg_c <= pc[P-1];

    // etapa 3: lectura síncrona de la tabla
    ms <= make_table(dir_s);
    mc <= make_table(dir_c);
    ns <= neg_s;
    nc <= neg_c;

    // etapa 4: signo
    seno <= (ns) ? -signed({1'b0, ms}) : signed({1'b0, ms});
    coseno <= (nc) ? -signed({1'b0, mc}) : signed({1'b0, mc});
  end
end

endmodule
