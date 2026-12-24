// Solución del ejercicio 38.9: el NCO de 43a-nco con una entrada de
// desfase de P bits que se suma a la fase truncada (modulación de fase).
module nco_fase #(
  parameter N = 32,
  parameter P = 12,
  parameter A = 16
) (
  input  wire                clk,
  input  wire                rst,
  input  wire [N-1:0]        fcw,
  input  wire [P-1:0]        desfase,   // 2^P = una vuelta
  output reg  signed [A-1:0] seno,
  output reg  signed [A-1:0] coseno
);
  localparam M = P - 2;
  reg [A-2:0] tabla [0:(1<<M)-1];
  initial $readmemh("tabla_cuarto.hex", tabla);

  reg [N-1:0] fase = 0;
  always @(posedge clk)
    fase <= rst ? 0 : fase + fcw;

  // el único cambio: la fase truncada más el desfase, módulo 2^P
  wire [P-1:0] ps = fase[N-1 -: P] + desfase;
  wire [P-1:0] pc = ps + (1 << M);
  reg  [M-1:0] dir_s, dir_c;
  reg          neg_s, neg_c;
  always @(posedge clk) begin
    dir_s <= ps[M] ? ~ps[M-1:0] : ps[M-1:0];
    dir_c <= pc[M] ? ~pc[M-1:0] : pc[M-1:0];
    neg_s <= ps[P-1];
    neg_c <= pc[P-1];
  end
  reg [A-2:0] ms, mc;
  reg         ns, nc;
  always @(posedge clk) begin
    ms <= tabla[dir_s];  mc <= tabla[dir_c];
    ns <= neg_s;         nc <= neg_c;
  end
  always @(posedge clk) begin
    seno   <= ns ? -$signed({1'b0, ms}) : $signed({1'b0, ms});
    coseno <= nc ? -$signed({1'b0, mc}) : $signed({1'b0, mc});
  end
endmodule
