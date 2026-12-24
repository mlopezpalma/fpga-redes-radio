// NCO: acumulador de fase de N bits y tabla de un cuarto de onda.
// La fase se trunca a P bits: los 2 de arriba dan el cuadrante y los
// P-2 siguientes, la entrada de la tabla (2^(P-2) palabras de A bits).
module nco #(
  parameter N = 32,  // bits del acumulador de fase
  parameter P = 12,  // bits de fase que direccionan la tabla
  parameter A = 16   // bits de la amplitud (con signo)
) (
  input  wire                clk,
  input  wire                rst,
  input  wire [N-1:0]        fcw,     // palabra de sintonía
  output reg  signed [A-1:0] seno,
  output reg  signed [A-1:0] coseno
);
  localparam M = P - 2;
  reg [A-2:0] tabla [0:(1<<M)-1];    // solo valores positivos
  initial $readmemh("tabla_cuarto.hex", tabla);

  // etapa 1: acumulador de fase
  reg [N-1:0] fase = 0;
  always @(posedge clk)
    fase <= rst ? 0 : fase + fcw;

  // etapa 2: cuadrante y dirección del seno y del coseno
  wire [P-1:0] ps = fase[N-1 -: P];
  wire [P-1:0] pc = ps + (1 << M);   // cos(x) = sen(x + π/2)
  reg  [M-1:0] dir_s, dir_c;
  reg          neg_s, neg_c;
  always @(posedge clk) begin
    dir_s <= ps[M] ? ~ps[M-1:1] : ps[M-1:0];  // cuadrantes 1 y 3: espejo
    dir_c <= pc[M] ? ~pc[M-1:0] : pc[M-1:0];
    neg_s <= ps[P-1];                          // cuadrantes 2 y 3: negativo
    neg_c <= pc[P-1];
  end

  // etapa 3: lectura síncrona de la tabla (cabe en una BRAM)
  reg [A-2:0] ms, mc;
  reg         ns, nc;
  always @(posedge clk) begin
    ms <= tabla[dir_s];  mc <= tabla[dir_c];
    ns <= neg_s;         nc <= neg_c;
  end

  // etapa 4: signo
  always @(posedge clk) begin
    seno   <= ns ? -$signed({1'b0, ms}) : $signed({1'b0, ms});
    coseno <= nc ? -$signed({1'b0, mc}) : $signed({1'b0, mc});
  end
endmodule
