// Mezclador IQ: baja una señal real x[n] a banda base con el NCO de 43a.
// i[n] = x[n]·cos θ[n] y q[n] = −x[n]·sen θ[n], redondeados a W + 1 bits.
module mezclador_iq #(
  parameter W = 12               // bits de la muestra del ADC (con signo)
) (
  input  wire                clk,
  input  wire                rst,
  input  wire [31:0]         fcw,  // palabra de sintonía del oscilador local
  input  wire signed [W-1:0] x,    // muestra real del ADC
  output reg  signed [W:0]   i,    // fase
  output reg  signed [W:0]   q     // cuadratura
);
  localparam A = 16;             // bits del seno y el coseno del NCO
  localparam R = A - 1;          // bits que se quitan al redondear

  // oscilador local: 43a-nco, latencia de 4 ciclos
  wire signed [A-1:0] seno, coseno;
  nco #(.N(32), .P(12), .A(A)) lo (
    .clk(clk), .rst(rst), .fcw(fcw), .seno(seno), .coseno(coseno));

  // x espera 4 ciclos para llegar junto a su muestra del oscilador
  reg signed [W-1:0] xd1, xd2, xd3, xd4;
  always @(posedge clk) begin
    xd1 <= x;  xd2 <= xd1;  xd3 <= xd2;  xd4 <= xd3;
  end

  // ciclo 5: dos productos de W × A bits (dos DSP)
  reg signed [W+A-1:0] pi, pq;
  always @(posedge clk) begin
    pi <= xd4 * coseno;
    pq <= xd4 * seno;
  end

  // ciclo 6: redondeo; q lleva el signo menos de e^(−jθ)
  wire signed [W+A:0] ri = pi + (1 <<< (R-1));
  wire signed [W+A:0] rq = (1 <<< (R-1)) - pq;
  always @(posedge clk) begin
    i <= ri >>> R;
    q <= rq >>> R;
  end
endmodule
