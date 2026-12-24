// Modulación vectorial (SVPWM) por inyección de secuencia cero.
// Entra el vector de tensión (valfa, vbeta) en fracción del bus: 2^(W-1)
// es V_dc. Sale el PWM centrado de las tres ramas del puente.
module svpwm #(
  parameter W  = 16,      // bits de valfa y vbeta
  parameter B  = 11,      // bits de la portadora: periodo de 2·2^B ciclos
  parameter C3 = 56756    // √3/2·2^16
) (
  input  wire                clk,
  input  wire                rst,
  input  wire                val_ent,
  input  wire signed [W-1:0] valfa,
  input  wire signed [W-1:0] vbeta,
  output reg                 val_sal,    // ca, cb, cc nuevos
  output reg         [B:0]   ca,         // comparaciones: 0 … 2^B
  output reg         [B:0]   cb,
  output reg         [B:0]   cc,
  output reg         [B-1:0] portadora,  // contador triangular
  output reg                 pwm_a,
  output reg                 pwm_b,
  output reg                 pwm_c,
  output reg                 pico        // centro del periodo: medir aquí
);
  localparam signed [17:0] K3 = C3;
  localparam S = W - 1 - B;              // de fracción de V_dc a cuentas
  localparam M = 1 << B;

  // etapa 1: √3/2·vβ
  reg signed [W+17:0] p;
  reg signed [W-1:0]  a1;
  reg                 v1;
  always @(posedge clk) begin
    p  <= vbeta * K3;
    a1 <= valfa;
    v1 <= rst ? 1'b0 : val_ent;
  end

  // etapa 2: Clarke inversa, va = vα, vb,c = −vα/2 ± √3/2·vβ
  wire signed [W+1:0] t = (p + (1 << 15)) >>> 16;
  wire signed [W+1:0] h = a1 >>> 1;
  reg  signed [W+1:0] va, vb, vc;
  reg                 v2;
  always @(posedge clk) begin
    va <= a1;
    vb <= t - h;
    vc <= -t - h;
    v2 <= rst ? 1'b0 : v1;
  end

  // etapa 3: máximo y mínimo de las tres
  wire signed [W+1:0] mx_ab = (va > vb) ? va : vb;
  wire signed [W+1:0] mn_ab = (va > vb) ? vb : va;
  reg  signed [W+1:0] mx, mn, va3, vb3, vc3;
  reg                 v3;
  always @(posedge clk) begin
    mx  <= (mx_ab > vc) ? mx_ab : vc;
    mn  <= (mn_ab < vc) ? mn_ab : vc;
    va3 <= va;
    vb3 <= vb;
    vc3 <= vc;
    v3  <= rst ? 1'b0 : v2;
  end

  // etapa 4: secuencia cero v0 = −(máx + mín)/2
  reg signed [W+2:0] v0;
  reg signed [W+1:0] va4, vb4, vc4;
  reg                v4;
  always @(posedge clk) begin
    v0  <= -((mx + mn) >>> 1);
    va4 <= va3;
    vb4 <= vb3;
    vc4 <= vc3;
    v4  <= rst ? 1'b0 : v3;
  end

  // etapa 5: u = v + v0 + medio LSB + M/2, ya en la escala de 2^S
  localparam signed [W+2:0] DESP = (1 << (S - 1)) + ((M >> 1) << S);
  reg signed [W+2:0] ua, ub, uc;
  reg                v5;
  always @(posedge clk) begin
    ua <= va4 + v0 + DESP;
    ub <= vb4 + v0 + DESP;
    uc <= vc4 + v0 + DESP;
    v5 <= rst ? 1'b0 : v4;
  end

  // etapa 6: c = u/2^S saturado entre 0 y M
  function [B:0] cuenta;
    input signed [W+2:0] u;
    reg   signed [W+2:0] c;
    begin
      c = u >>> S;
      cuenta = (c < 0) ? 0 : (c > M) ? M : c[B:0];
    end
  endfunction
  always @(posedge clk) begin
    if (rst) begin                       // 50 %: tensión nula
      ca <= M >> 1;
      cb <= M >> 1;
      cc <= M >> 1;
    end else if (v5) begin
      ca <= cuenta(ua);
      cb <= cuenta(ub);
      cc <= cuenta(uc);
    end
    val_sal <= rst ? 1'b0 : v5;
  end

  // portadora triangular 0 … M−1 … 0; las comparaciones activas se
  // cargan al empezar cada periodo, para que no haya pulsos partidos
  reg         baja;
  reg [B:0]   qa, qb, qc;
  always @(posedge clk) begin
    if (rst) begin
      portadora <= 0;
      baja      <= 1'b0;
      qa <= M >> 1;
      qb <= M >> 1;
      qc <= M >> 1;
      {pwm_a, pwm_b, pwm_c, pico} <= 4'b0;
    end else begin
      if (!baja) begin
        if (portadora == M - 1) baja <= 1'b1;
        else portadora <= portadora + 1'b1;
      end else if (portadora == 0) begin
        baja <= 1'b0;
        qa <= ca;
        qb <= cb;
        qc <= cc;
      end else
        portadora <= portadora - 1'b1;
      pwm_a <= {1'b0, portadora} < qa;
      pwm_b <= {1'b0, portadora} < qb;
      pwm_c <= {1'b0, portadora} < qc;
      pico  <= !baja && (portadora == M - 1);
    end
  end
endmodule
