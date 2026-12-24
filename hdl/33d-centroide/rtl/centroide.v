// Umbral y momentos de cada imagen para seguir un objeto claro sobre fondo oscuro.
// Entrada: el flujo de captura.v, sobel.v o mediana.v (val_e, sof_e, pix_e).
// Por imagen: n píxeles con pix > umbral, sx = suma de x, sy = suma de y y la caja.
// Los resultados de una imagen salen con el sof de la siguiente (listo, 1 ciclo).
module centroide #(
  parameter ANCHO = 160,
  parameter ALTO = 120,
  parameter BPP = 8,
  parameter AW = $clog2(ANCHO),
  parameter HW = $clog2(ALTO),
  parameter WN = $clog2(ANCHO * ALTO + 1),
  parameter WX = $clog2(ANCHO * ALTO * (ANCHO - 1) + 1),
  parameter WY = $clog2(ANCHO * ALTO * (ALTO - 1) + 1)
) (
  input  wire           clk,
  input  wire           rst,
  input  wire           val_e,
  input  wire           sof_e,
  input  wire [BPP-1:0] pix_e,
  input  wire [BPP-1:0] umbral,
  output reg            listo,
  output reg  [WN-1:0]  n,
  output reg  [WX-1:0]  sx,
  output reg  [WY-1:0]  sy,
  output reg  [AW-1:0]  xmin, xmax,
  output reg  [HW-1:0]  ymin, ymax
);
  // etapa 1: posición del píxel y comparación con el umbral
  reg [AW-1:0] col, x1;
  reg [HW-1:0] fila, y1;
  reg          v1, s1, o1;
  wire [AW-1:0] c_act = sof_e ? {AW{1'b0}} : col;
  wire [HW-1:0] f_act = sof_e ? {HW{1'b0}} : fila;
  always @(posedge clk) begin
    if (val_e) begin
      x1   <= c_act;
      y1   <= f_act;
      o1   <= pix_e > umbral;
      s1   <= sof_e;
      col  <= (c_act == ANCHO - 1) ? {AW{1'b0}} : c_act + 1'b1;
      fila <= (c_act == ANCHO - 1) ? f_act + 1'b1 : f_act;
    end
    v1 <= val_e & ~rst;
    if (rst) begin
      col <= 0; fila <= 0;
    end
  end
  // etapa 2: acumuladores; con sof se entregan y vuelven a empezar
  reg [WN-1:0] an;
  reg [WX-1:0] ax;
  reg [WY-1:0] ay;
  reg [AW-1:0] bx0, bx1;
  reg [HW-1:0] by0, by1;
  wire         o = v1 & o1;
  always @(posedge clk) begin
    listo <= v1 & s1;
    if (v1 & s1) begin
      n <= an; sx <= ax; sy <= ay;
      xmin <= bx0; xmax <= bx1; ymin <= by0; ymax <= by1;
    end
    if (v1) begin
      an  <= (s1 ? 0 : an) + o;
      ax  <= (s1 ? 0 : ax) + (o ? x1 : 0);
      ay  <= (s1 ? 0 : ay) + (o ? y1 : 0);
      bx0 <= (o && (s1 || x1 < bx0)) ? x1 : (s1 ? {AW{1'b1}} : bx0);
      bx1 <= (o && (s1 || x1 > bx1)) ? x1 : (s1 ? {AW{1'b0}} : bx1);
      by0 <= (o && (s1 || y1 < by0)) ? y1 : (s1 ? {HW{1'b1}} : by0);
      by1 <= (o && (s1 || y1 > by1)) ? y1 : (s1 ? {HW{1'b0}} : by1);
    end
    if (rst) begin
      listo <= 1'b0; an <= 0; ax <= 0; ay <= 0;
      bx0 <= {AW{1'b1}}; bx1 <= 0; by0 <= {HW{1'b1}}; by1 <= 0;
    end
  end
endmodule
