// Filtro de Sobel en flujo: |Gx| + |Gy| saturado a BPP bits, un píxel por ciclo.
// Latencia: 4 ciclos de val_e a val_s. Fuera de la imagen (dentro = 0) da 0.
// La salida k corresponde a la ventana centrada en el píxel (y-1, x-1).
module sobel #(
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
  localparam G = BPP + 3;   // |Gx| <= 4 (2^BPP - 1): BPP + 2 bits y signo
  wire             vv, sv, dv;
  wire [9*BPP-1:0] v;
  ventana3x3 #(.ANCHO(ANCHO), .BPP(BPP)) u_ventana (
    .clk(clk), .rst(rst), .val_e(val_e), .sof_e(sof_e), .pix_e(pix_e),
    .val_s(vv), .sof_s(sv), .dentro(dv), .ventana(v));
  // los nueve píxeles, extendidos con un cero para operar con signo
  wire signed [G-1:0] p0 = {3'b000, v[0*BPP +: BPP]};
  wire signed [G-1:0] p1 = {3'b000, v[1*BPP +: BPP]};
  wire signed [G-1:0] p2 = {3'b000, v[2*BPP +: BPP]};
  wire signed [G-1:0] p3 = {3'b000, v[3*BPP +: BPP]};
  wire signed [G-1:0] p5 = {3'b000, v[5*BPP +: BPP]};
  wire signed [G-1:0] p6 = {3'b000, v[6*BPP +: BPP]};
  wire signed [G-1:0] p7 = {3'b000, v[7*BPP +: BPP]};
  wire signed [G-1:0] p8 = {3'b000, v[8*BPP +: BPP]};
  // etapa 3: los dos gradientes (sumas de seis términos con pesos 1 y 2)
  reg signed [G-1:0] gx, gy;
  reg                v3, s3, d3;
  always @(posedge clk) begin
    gx <= (p2 + (p5 <<< 1) + p8) - (p0 + (p3 <<< 1) + p6);
    gy <= (p6 + (p7 <<< 1) + p8) - (p0 + (p1 <<< 1) + p2);
    v3 <= vv & ~rst;
    s3 <= sv;
    d3 <= dv;
  end
  // etapa 4: |Gx| + |Gy| y saturación
  wire [G-1:0] ax = gx[G-1] ? -gx : gx;
  wire [G-1:0] ay = gy[G-1] ? -gy : gy;
  wire [G:0]   m  = ax + ay;
  always @(posedge clk) begin
    if (!d3)
      pix_s <= 0;
    else if (m > (1 << BPP) - 1)
      pix_s <= {BPP{1'b1}};
    else
      pix_s <= m[BPP-1:0];
    val_s <= v3 & ~rst;
    sof_s <= s3;
  end
endmodule
