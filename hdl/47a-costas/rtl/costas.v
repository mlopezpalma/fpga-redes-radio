// Lazo de Costas de 2.º orden para BPSK y QPSK, una muestra por ciclo.
// Mezclador complejo con el NCO de hdl/43a-nco, detector de fase,
// filtro PI con ganancias 2^GP y 2^GI, y el acumulador del NCO.
module costas #(
  parameter W  = 12,   // bits de la entrada I y Q (con signo)
  parameter GP = 14,   // ganancia proporcional: err·2^GP
  parameter GI = 8     // ganancia integral: err·2^GI
) (
  input  wire                clk,
  input  wire                rst,
  input  wire                qpsk,    // 0: detector BPSK; 1: QPSK
  input  wire [31:0]         fcw0,    // frecuencia nominal del NCO
  input  wire signed [W-1:0] ent_i,
  input  wire signed [W-1:0] ent_q,
  output reg  signed [W:0]   sal_i,   // x · e^(-jθ̂)
  output reg  signed [W:0]   sal_q,
  output reg  signed [W+1:0] err,     // salida del detector
  output reg  signed [31:0]  frec     // integrador: frecuencia estimada
);
  localparam N = 32, P = 12, A = 16;   // los del NCO de 43a
  reg  [N-1:0]         fcw_r;
  wire signed [A-1:0]  seno, coseno;
  nco #(.N(N), .P(P), .A(A)) u_nco (
    .clk(clk), .rst(rst), .fcw(fcw_r), .seno(seno), .coseno(coseno));

  // mezclador: y = x·(cos θ̂ − j·sen θ̂), productos y luego sumas
  reg  signed [W+A-1:0] pii, pqs, pqc, pis;
  wire signed [W+A:0]   si = pii + pqs;
  wire signed [W+A:0]   sq = pqc - pis;

  always @(posedge clk) begin
    if (rst) begin
      pii <= 0;  pqs <= 0;  pqc <= 0;  pis <= 0;
      sal_i <= 0;  sal_q <= 0;  err <= 0;  frec <= 0;  fcw_r <= 0;
    end else begin
      pii <= ent_i * coseno;   pqs <= ent_q * seno;
      pqc <= ent_q * coseno;   pis <= ent_i * seno;
      sal_i <= si[W+A-1:A-1];  // divide entre 2^(A-1)
      sal_q <= sq[W+A-1:A-1];
      // detector: signo(I)·Q, y en QPSK además − signo(Q)·I
      err <= (sal_i < 0 ? -sal_q : sal_q)
           - (qpsk ? (sal_q < 0 ? -sal_i : sal_i) : 0);
      // filtro PI: el integrador guarda la frecuencia
      frec  <= frec + (err <<< GI);
      fcw_r <= $signed(fcw0) + (err <<< GP) + frec;
    end
  end
endmodule
