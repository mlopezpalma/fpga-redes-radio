module kalman(
  input clk,
  input rst,
  input [15:0] w,   // giróscopo (LSB)
  input [47:16] z,  // acelerómetro (pasos)
  output reg val_sal, // salida válida un ciclo después de val_ent
  output reg signed [31:0] theta, // ángulo en pasos del giróscopo
  output reg signed [15:0] sesgo, // sesgo del giróscopo en LSB
  output reg anom, // anomalía
  output reg signed [23:0] k0   // corrección del ángulo (Q0)
);

reg signed [47:16] theta_, b_; // ángulo y sesgo predichos
reg signed [47:16] p00_, p01_, p11_; // incertidumbre de los dos estados
reg signed [23:0] k1; // corrección del sesgo

parameter WP = 48, FP = 16;

// constantes (enteros)
parameter Q00 = {WP{43}}, Q11 = {WP{1024}};
parameter R = {WP{9_000_000}}, P0 = {WP{1 << 28}}, PB0 = {WP{1 << 22}};
parameter LATENCIA_MAX = 90;

// redondeo (aritmético)
function [WP-1:0] red(v, s);
  if(s > 0) begin
    v = v + (1 << (s - 1));
  end
  return {v >> s};
endfunction

// división con resto bit a bit
function [KB+SK-1:0] divide(n, d, bits);
  reg q, r;
  for(i = 0; i < bits; i++) begin
    r = r << 1;
    q = q << 1;
    if(r >= d) begin
      r = r - d;
      q = q | 1;
    end
  end
  return q;
endfunction

// ajuste de un valor a un número de bits con signo
function [WP-1:0] ajusta(v, bits);
  v = v & ((1 << bits) - 1);
  if(v >> (bits - 1)) begin
    v = v - (1 << bits);
  end
  return v;
endfunction

// filtro de Kalman
always @(posedge clk or posedge rst) begin
  if(rst) begin
    theta_ <= {WP{0}};
    b_ <= {WP{0}};
    p00_ <= P0;
    p01_ <= {WP{0}};
    p11_ <= PB0;
    k1 <= {KB+SK{0}};
    val_sal <= 0;
  end else begin
    // predicción
    theta_pred = theta_ + (w << FP) - b_;
    p00_pred = p00_ - 2 * p01_ + p11_ + Q00;
    p01_pred = p01_ - p11_;
    p11_pred = p11_ + Q11;

    // innovación
    y = z - theta_pred;
    s = p00_pred + R;

    // anomalía
    yi = {WP{y}};
    sat = (~yi[WP-1] & (yi < 1 << (WY-1)));
    anom <= sat | ((yi*yi) >> FP > GAMMA * s);

    // corrección
    if(anom && compuerta && nrech < NREJ) begin
      theta_ <= theta_pred;
      p00_ <= p00_pred;
      p01_ <= p01_pred;
      p11_ <= p11_pred;
      nrech <= nrech + 1;
    end else begin
      k0 = divide(p00_pred, s, KB);
      a = abs(p01_);
      k1m = (1 << KB) - 1 if(a >= s) else min(divide(a, s, KB+SK), (1 << KB) - 1);
      k1 <= -k1m if(p01_ < 0) else k1m;
      theta_ <= theta_pred + red(k0 * y, KB);
      b_ <= b_ + red(k1 * y, KB+SK);
      p00_ <= p00_pred - red(k0 * p00_pred, KB);
      p01_ <= p01_pred - red(k0 * p01_pred, KB);
      p11_ <= p11_pred - red(k1 * p01_pred, KB+SK);
    end

    // salida
    val_sal <= 1;
    theta <= ajusta(theta_, WP);
    sesgo <= b_;
    k0 <= k0;
  end
end

reg nrech; // número de medidas rechazadas seguidas

parameter [15:0] w, z; // entradas (giróscopo y acelerómetro)
parameter KB = 24, SK = 4; // bits del producto y·y en la prueba de anomalía
parameter GAMMA = 16; // umbral de y²/S
parameter NREJ = 10; // como máximo, 10 medidas rechazadas seguidas

endmodule
