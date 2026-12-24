// Detector de anomalías de un robot (59d): el Kalman de 40b, el residuo
// r = sat16((z - θ) >>> 2) y el clasificador de 31c con tramas de 64 muestras.
// Los dos módulos se instancian desde sus carpetas; pesos propios en rtl/.
module anomalias (
  input  wire               clk,
  input  wire               rst,
  input  wire               val_ent,    // muestra de la IMU (100 por segundo)
  input  wire signed [15:0] w,          // giróscopo (LSB)
  input  wire signed [31:0] z,          // ángulo del acelerómetro (pasos)
  output wire               r_val,      // un ciclo: residuo nuevo
  output reg  signed [15:0] r,          // residuo / 4, saturado
  output wire signed [31:0] theta,      // ángulo estimado (pasos)
  output wire               val_sal,    // un ciclo: trama clasificada
  output wire        [1:0]  clase,      // 0 normal, 1 golpes, 2 vibración, 3 atasco
  output wire signed [23:0] punt
);
  // ---- el Kalman de 40b, con sus parámetros del MPU-6050
  wire               k_val;
  wire signed [31:0] k_sesgo;
  wire               k_anom;
  wire        [23:0] k_k0;
  kalman u_kal (
    .clk(clk), .rst(rst), .val_ent(val_ent), .w(w), .z(z),
    .val_sal(k_val), .theta(theta), .sesgo(k_sesgo), .anom(k_anom), .k0(k_k0));

  // ---- residuo: z se guarda hasta que sale θ
  reg  signed [31:0] zh;
  reg                rv;
  wire signed [31:0] d = (zh - theta) >>> 2;
  always @(posedge clk) begin
    if (val_ent) zh <= z;
    rv <= k_val && !rst;
    if (k_val)
      r <= (d > 32'sd32767)  ?  16'sd32767 :
           (d < -32'sd32768) ? -16'sd32768 : d[15:0];
  end
  assign r_val = rv;

  // ---- el clasificador de 31c: tramas de 2^6 muestras
  wire signed [9:0] f0, f1, f2, f3;
  clasificador #(.W(16), .LN(6)) u_cls (
    .clk(clk), .rst(rst), .val_ent(rv), .x(r),
    .val_sal(val_sal), .clase(clase), .punt(punt),
    .f0(f0), .f1(f1), .f2(f2), .f3(f3));
endmodule
