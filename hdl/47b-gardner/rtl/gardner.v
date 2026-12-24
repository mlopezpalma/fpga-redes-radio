// Recuperación de reloj de Gardner con dos muestras por símbolo.
// Interpolador de Farrow parabólico (α = 1/2), detector de Gardner,
// filtro PI y contador módulo 1 que da el aviso de símbolo y μ.
module gardner #(
  parameter W  = 12,   // bits de la entrada (con signo)
  parameter F  = 16,   // bits de fracción del contador y del paso
  parameter MU = 12,   // bits de μ
  parameter GP = 11,   // proporcional: e >>> GP
  parameter GI = 18    // integral: (Σe) >>> GI
) (
  input  wire                clk,
  input  wire                rst,
  input  wire signed [W-1:0] ent,       // una muestra por ciclo
  output reg  signed [W+2:0] sal,       // interpolante en el símbolo
  output reg                 sal_val,
  output reg  signed [31:0]  err,       // salida del detector
  output reg  [F-1:0]        paso       // w: fracción de símbolo por muestra
);
  // Farrow, etapa 1: ventana x[m-1..m+2] = d3..d0 y coeficientes (por 2)
  reg  signed [W-1:0]  d0, d1, d2, d3;
  reg  signed [W+1:0]  v2;
  reg  signed [W+2:0]  v1;
  reg  signed [W-1:0]  v0, v0b;
  reg  [MU-1:0]        mu, mu1, mu2;
  reg  signed [W+3:0]  t;
  reg  signed [W+2:0]  y, ymid, ysim;
  wire signed [W+MU+2:0] p1 = v2 * $signed({1'b0, mu1});
  wire signed [W+MU+4:0] p2 = t  * $signed({1'b0, mu2});
  always @(posedge clk) begin
    d0 <= ent;  d1 <= d0;  d2 <= d1;  d3 <= d2;
    v2 <= d0 - d1 - d2 + d3;
    v1 <= -d0 + 3 * d1 - d2 - d3;
    v0 <= d2;  mu1 <= mu;
    // etapas 2 y 3: Horner, y = ((v2·μ + v1)·μ)/2 + v0
    t  <= (p1 >>> MU) + v1;
    v0b <= v0;  mu2 <= mu1;
    y  <= (p2 >>> (MU + 1)) + v0b;
  end

  // contador módulo 1, aviso de símbolo y μ = η/w ≈ 2η
  reg  [F-1:0]  eta;
  reg  [3:0]    stb;          // aviso retrasado hasta su interpolante
  wire          und = eta < paso;
  // detector y filtro PI
  reg                  ev;
  reg  signed [39:0]   integ;
  wire signed [W+3:0]  dif = y - ysim;
  always @(posedge clk) begin
    if (rst) begin
      eta <= 0;  mu <= 0;  stb <= 0;  paso <= 1 << (F - 1);
      err <= 0;  ev <= 0;  integ <= 0;  ysim <= 0;  ymid <= 0;
      sal <= 0;  sal_val <= 0;
    end else begin
      eta <= eta - paso;
      if (und)
        mu <= eta[F-1] ? {MU{1'b1}} : eta[F-2 -: MU];
      stb <= {stb[2:0], und};
      ymid <= y;
      sal_val <= stb[3];
      ev <= stb[3];
      if (stb[3]) begin       // Gardner: e = y(k-1/2)·(y(k) − y(k-1))
        err  <= ymid * dif;
        ysim <= y;
        sal  <= y;
      end
      if (ev) begin           // un ajuste del paso por símbolo
        integ <= integ + err;
        paso  <= (1 << (F - 1)) + (err >>> GP) + (integ >>> GI);
      end
    end
  end
endmodule
