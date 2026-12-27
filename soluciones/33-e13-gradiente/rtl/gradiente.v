// Gradiente morfológico en grises sobre ventana3x3 de 33a: máximo menos
// mínimo de los nueve píxeles (dilatación menos erosión con un cuadrado de
// 3x3). Fuera de la imagen da 0. Latencia: 4 ciclos de val_e a val_s.
module gradiente #(
  parameter ANCHO = 160,
  parameter BPP = 8
) (
  input  wire           clk,
  input  wire           rst,
  input  wire           val_e,
  input  wire           sof_e,
  input  wire [BPP-1:0] pix_e,
  output reg            val_s,
  output reg            sof_s,
  output reg  [BPP-1:0] pix_s
);
  wire             vv, sv, dv;
  wire [9*BPP-1:0] v;
  ventana3x3 #(.ANCHO(ANCHO), .BPP(BPP)) u_ventana (
    .clk(clk), .rst(rst), .val_e(val_e), .sof_e(sof_e), .pix_e(pix_e),
    .val_s(vv), .sof_s(sv), .dentro(dv), .ventana(v));
  function [BPP-1:0] mx(input [BPP-1:0] a, input [BPP-1:0] b);
    mx = (a > b) ? a : b;
  endfunction
  function [BPP-1:0] mn(input [BPP-1:0] a, input [BPP-1:0] b);
    mn = (a < b) ? a : b;
  endfunction
  // etapa 3: máximo y mínimo de cada fila
  reg [BPP-1:0] M0, M1, M2, m0, m1, m2;
  reg           v3, s3, d3;
  always @(posedge clk) begin
    M0 <= mx(mx(v[0*BPP +: BPP], v[1*BPP +: BPP]), v[2*BPP +: BPP]);
    M1 <= mx(mx(v[3*BPP +: BPP], v[4*BPP +: BPP]), v[5*BPP +: BPP]);
    M2 <= mx(mx(v[6*BPP +: BPP], v[7*BPP +: BPP]), v[8*BPP +: BPP]);
    m0 <= mn(mn(v[0*BPP +: BPP], v[1*BPP +: BPP]), v[2*BPP +: BPP]);
    m1 <= mn(mn(v[3*BPP +: BPP], v[4*BPP +: BPP]), v[5*BPP +: BPP]);
    m2 <= mn(mn(v[6*BPP +: BPP], v[7*BPP +: BPP]), v[8*BPP +: BPP]);
    v3 <= vv & ~rst; s3 <= sv; d3 <= dv;
  end
  // etapa 4: máximo de los máximos menos mínimo de los mínimos
  wire [BPP-1:0] M = mx(mx(M0, M1), M2);
  wire [BPP-1:0] m = mn(mn(m0, m1), m2);
  always @(posedge clk) begin
    pix_s <= d3 ? M - m : {BPP{1'b0}};
    val_s <= v3 & ~rst;
    sof_s <= s3;
  end
endmodule
