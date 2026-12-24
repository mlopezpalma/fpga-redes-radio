// Generador de temporización de vídeo (VGA, DVI, HDMI). Dos contadores, de
// píxel (h) y de línea (v), y comparaciones con las cuatro zonas de cada
// eje: activa, pórtico delantero, sincronismo y pórtico trasero. Por
// defecto, 640 x 480 a 60 Hz de VESA DMT (reloj de 25,175 MHz).
module vga_timing #(
  parameter H_ACT = 640, H_FP = 16, H_SYNC = 96, H_BP = 48,
  parameter V_ACT = 480, V_FP = 10, V_SYNC = 2,  V_BP = 33,
  parameter H_POL = 0,   V_POL = 0   // 1 = pulso de sincronismo positivo
) (
  input  wire        clk,
  input  wire        rst,
  output reg         hsync,
  output reg         vsync,
  output reg         de,           // 1 = píxel visible
  output reg  [11:0] x,            // columna (vale fuera de la zona activa)
  output reg  [11:0] y             // línea
);
  localparam H_TOT = H_ACT + H_FP + H_SYNC + H_BP;
  localparam V_TOT = V_ACT + V_FP + V_SYNC + V_BP;
  reg [11:0] h, v;

  always @(posedge clk) begin
    if (rst) begin
      h <= 0;
      v <= 0;
    end else if (h == H_TOT - 1) begin
      h <= 0;
      v <= (v == V_TOT - 1) ? 12'd0 : v + 1'b1;
    end else
      h <= h + 1'b1;
  end

  // salidas registradas: todas llevan el mismo ciclo de retraso
  always @(posedge clk) begin
    if (rst) begin
      {de, x, y} <= 0;
      hsync <= !H_POL;
      vsync <= !V_POL;
    end else begin
      de    <= (h < H_ACT) && (v < V_ACT);
      hsync <= (h >= H_ACT + H_FP && h < H_ACT + H_FP + H_SYNC) ? H_POL : !H_POL;
      vsync <= (v >= V_ACT + V_FP && v < V_ACT + V_FP + V_SYNC) ? V_POL : !V_POL;
      x <= h;
      y <= v;
    end
  end
endmodule
