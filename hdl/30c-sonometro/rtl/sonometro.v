// Sonómetro (30c): nivel en dBFS de ventanas de 2^K muestras.
//   S = suma de x^2;  nivel = 10 log10(2) (log2 S - (K + 2W - 3))
// en dieciseisavos de dB (0 = seno de fondo de escala). El log2 sale
// del uno más alto de S (parte entera) y de una tabla de 2^T entradas
// con los T bits siguientes (parte fraccionaria, F bits).
module sonometro #(
  parameter W = 16,                     // bits de la muestra
  parameter K = 12,                     // ventana de 2^K muestras
  parameter T = 6,                      // bits de dirección de la tabla
  parameter F = 8                       // bits fraccionarios del log2
) (
  input  wire                clk,
  input  wire                rst,
  input  wire signed [W-1:0] x,
  input  wire                x_val,
  output reg  signed [15:0]  nivel,     // 1/16 dB
  output reg                 nivel_val
);
  localparam A  = 2*W + K;              // bits de la suma
  localparam WE = $clog2(A);            // bits de la parte entera
  localparam S  = 16;
  localparam signed [17:0] C = 12330;   // 10 log10(2) * 16 * 2^S / 2^F
  localparam [WE+F:0] OFS = (K + 2*W - 3) << F;

  reg [F-1:0] tab [0:(1<<T)-1];
  initial $readmemh("log2_tabla.hex", tab);

  // etapa 1: cuadrado (un DSP)
  reg [2*W-1:0] p;
  reg           v1;
  always @(posedge clk) begin
    p  <= x * x;
    v1 <= rst ? 1'b0 : x_val;
  end

  // etapa 2: acumulador de la ventana
  reg [A-1:0] acc, suma;
  reg [K-1:0] n;
  reg         v2;
  always @(posedge clk) begin
    v2 <= 1'b0;
    if (rst) begin
      acc <= 0;  n <= 0;
    end else if (v1) begin
      n <= n + 1'b1;
      if (&n) begin                     // última muestra de la ventana
        suma <= acc + p;
        acc  <= 0;
        v2   <= 1'b1;
      end else
        acc <= acc + p;
    end
  end

  // etapa 3: uno más alto (e) y los T bits que le siguen (m)
  reg [WE-1:0] e, ec;
  reg [T-1:0]  m;
  reg          v3;
  reg [A-1:0]  norm;
  integer i;
  always @(*) begin
    ec = 0;
    for (i = 0; i < A; i = i + 1)
      if (suma[i]) ec = i;
    norm = suma << (A - 1 - ec);
  end
  always @(posedge clk) begin
    v3 <= rst ? 1'b0 : v2;
    e  <= ec;
    m  <= norm[A-2 -: T];
  end

  // etapa 4: log2 en coma fija, menos el fondo de escala
  reg signed [WE+F+1:0] lr;
  reg                   v4;
  always @(posedge clk) begin
    v4 <= rst ? 1'b0 : v3;
    lr <= $signed({2'b00, e, tab[m]}) - $signed({1'b0, OFS});
  end

  // etapa 5: a dieciseisavos de dB (un producto por constante)
  wire signed [WE+F+19:0] prod = lr * C + (1 <<< (S - 1));
  always @(posedge clk) begin
    nivel_val <= rst ? 1'b0 : v4;
    nivel     <= prod >>> S;
  end
endmodule
