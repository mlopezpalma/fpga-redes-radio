// Extractor de características de la CNN de MNIST: conv 3x3 (1 -> 4 canales),
// máximo 2x2, conv 3x3 (4 -> 8) y máximo 2x2, en flujo. Entra un píxel de 8 bits
// cada 16 ciclos como mínimo (F = 4 en conv1 y F = 32 en conv2, que recibe la
// mitad de píxeles). Cada capa sale por sus puertos para verificarla bit a bit.
module cnn (
  input  wire        clk,
  input  wire        rst,
  input  wire        val_e,
  input  wire        sof_e,
  input  wire [7:0]  pix_e,
  output wire        c1_val, p1_val, c2_val, val_s, sof_s,
  output wire [31:0] c1_pix, p1_pix,
  output wire [63:0] c2_pix, pix_s
);
  wire c1_sof, p1_sof, c2_sof;
  conv3x3 #(.ANCHO(28), .CI(1), .CO(4), .PI(1), .PO(1), .CAPA(1)) u_c1 (
    .clk(clk), .rst(rst), .val_e(val_e), .sof_e(sof_e), .pix_e(pix_e),
    .val_s(c1_val), .sof_s(c1_sof), .pix_s(c1_pix));
  maxpool2 #(.ANCHO(26), .C(4)) u_p1 (
    .clk(clk), .rst(rst), .val_e(c1_val), .sof_e(c1_sof), .pix_e(c1_pix),
    .val_s(p1_val), .sof_s(p1_sof), .pix_s(p1_pix));
  conv3x3 #(.ANCHO(13), .CI(4), .CO(8), .PI(1), .PO(1), .CAPA(2)) u_c2 (
    .clk(clk), .rst(rst), .val_e(p1_val), .sof_e(p1_sof), .pix_e(p1_pix),
    .val_s(c2_val), .sof_s(c2_sof), .pix_s(c2_pix));
  maxpool2 #(.ANCHO(11), .C(8)) u_p2 (
    .clk(clk), .rst(rst), .val_e(c2_val), .sof_e(c2_sof), .pix_e(c2_pix),
    .val_s(val_s), .sof_s(sof_s), .pix_s(pix_s));
endmodule
