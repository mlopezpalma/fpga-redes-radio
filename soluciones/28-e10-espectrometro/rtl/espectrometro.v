// Solución del ejercicio 23.10: espectrómetro = FFT de 28a + |X|² + suma de 2^L tramas.
// Saca el espectro acumulado (sin dividir) una vez cada 2^L tramas, en orden natural.
module espectrometro #(
  parameter N = 64, parameter W = 16, parameter L = 2
) (
  input  wire                  clk, rst,
  input  wire                  ent_val,
  input  wire signed [W-1:0]   ent_re, ent_im,
  output reg                   sal_val,
  output reg  [$clog2(N)-1:0]  sal_k,
  output reg  [2*W+L-1:0]      sal_pot           // suma de |X[k]|² en 2^L tramas
);
  localparam S = $clog2(N);
  wire f_val, f_ini;
  wire [S-1:0] f_k;
  wire signed [W-1:0] f_re, f_im;
  fft #(.N(N), .W(W)) u (.clk(clk), .rst(rst), .ent_val(ent_val), .ent_re(ent_re),
    .ent_im(ent_im), .sal_val(f_val), .sal_ini(f_ini), .sal_k(f_k), .sal_re(f_re),
    .sal_im(f_im));

  // etapa 1: cuadrados (2 DSP); etapa 2: suma y lectura; etapa 3: acumula y escribe
  reg [2*W-1:0] r2, i2, p;
  reg [S-1:0] k1, k2;
  reg v1, v2;
  reg [L-1:0] tr1, tr2, trama;               // trama dentro del grupo de 2^L
  reg [2*W+L-1:0] acc [0:N-1];
  reg [2*W+L-1:0] q;
  wire [2*W+L-1:0] s = (tr2 == 0) ? p : q + p;
  always @(posedge clk) begin
    v1 <= f_val && !rst;
    r2 <= f_re * f_re;                       // cuadrado con signo: siempre ≥ 0
    i2 <= f_im * f_im;
    k1 <= f_k;
    tr1 <= trama;
    v2 <= v1 && !rst;
    p  <= r2 + i2;
    k2 <= k1;
    tr2 <= tr1;
    q  <= acc[k1];                           // lee la suma de las tramas anteriores
    sal_val <= v2 && !rst && (&tr2);         // última trama del grupo
    if (v2) begin
      acc[k2] <= s;                          // escribe un ciclo después: otra dirección
      sal_k   <= k2;
      sal_pot <= s;
    end
    if (rst) trama <= 0;
    else if (f_val && f_k == N - 1) trama <= trama + 1'b1;
  end
endmodule
