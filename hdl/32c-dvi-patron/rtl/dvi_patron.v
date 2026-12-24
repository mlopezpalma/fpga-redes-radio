// Fuente DVI sin serializador: temporización (32a), patrón y tres
// codificadores TMDS (32b). Canal 0 = azul, con C0 = hsync y C1 = vsync;
// canales 1 (verde) y 2 (rojo) con C = 00. Los tres caracteres de 10 bits
// van a los serializadores de la placa (placas/top_tang_nano_20k.v).
module dvi_patron #(
  parameter H_ACT = 640, H_FP = 16, H_SYNC = 96, H_BP = 48,
  parameter V_ACT = 480, V_FP = 10, V_SYNC = 2,  V_BP = 33,
  parameter H_POL = 0,   V_POL = 0
) (
  input  wire       clk,           // reloj de píxel
  input  wire       rst,
  input  wire [1:0] sel,
  output wire [9:0] tmds0,         // azul
  output wire [9:0] tmds1,         // verde
  output wire [9:0] tmds2          // rojo
);
  wire        de_t, hs_t, vs_t, de, hs, vs;
  wire [11:0] x, y;
  wire [7:0]  r, g, b;

  vga_timing #(.H_ACT(H_ACT), .H_FP(H_FP), .H_SYNC(H_SYNC), .H_BP(H_BP),
               .V_ACT(V_ACT), .V_FP(V_FP), .V_SYNC(V_SYNC), .V_BP(V_BP),
               .H_POL(H_POL), .V_POL(V_POL))
    t (.clk(clk), .rst(rst), .hsync(hs_t), .vsync(vs_t), .de(de_t), .x(x), .y(y));

  patron #(.H_ACT(H_ACT), .V_ACT(V_ACT), .H_POL(H_POL), .V_POL(V_POL))
    p (.clk(clk), .rst(rst), .sel(sel), .de_i(de_t), .hs_i(hs_t), .vs_i(vs_t),
       .x(x), .y(y), .de(de), .hs(hs), .vs(vs), .r(r), .g(g), .b(b));

  tmds c0 (.clk(clk), .rst(rst), .de(de), .c({vs, hs}), .d(b), .q(tmds0));
  tmds c1 (.clk(clk), .rst(rst), .de(de), .c(2'b00),    .d(g), .q(tmds1));
  tmds c2 (.clk(clk), .rst(rst), .de(de), .c(2'b00),    .d(r), .q(tmds2));
endmodule
