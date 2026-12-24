// NCO con dither de fase: antes de truncar la fase a P bits se le suman
// D bits pseudoaleatorios de un LFSR. El resto es el NCO de 43a-nco.
module nco_dither #(
  parameter N = 32,  // bits del acumulador de fase
  parameter P = 12,  // bits de fase que direccionan la tabla
  parameter A = 16,  // bits de la amplitud (con signo)
  parameter D = 20   // bits de dither (D ≤ N - P; 0 lo apaga)
) (
  input  wire                clk,
  input  wire                rst,
  input  wire [N-1:0]        fcw,
  output reg  signed [A-1:0] seno,
  output reg  signed [A-1:0] coseno
);
  localparam M = P - 2;
  reg [A-2:0] tabla [0:(1<<M)-1];
  initial $readmemh("tabla_cuarto.hex", tabla);

  // etapa 1: acumulador de fase y LFSR de Galois de 32 bits
  reg [N-1:0] fase = 0;
  reg [31:0]  lfsr = 32'd1;
  always @(posedge clk) begin
    fase <= rst ? 0 : fase + fcw;
    lfsr <= rst ? 32'd1 : (lfsr >> 1) ^ (lfsr[0] ? 32'h80200003 : 32'd0);
  end

  // etapa 2: fase más dither, solo en los bits que se van a descartar
  reg [N-1:0] fd;
  always @(posedge clk)
    fd <= (D == 0) ? fase : fase + lfsr[(D > 0 ? D : 1)-1:0];

  // etapas 3 a 5: las mismas que en 43a-nco
  wire [P-1:0] ps = fd[N-1 -: P];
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
