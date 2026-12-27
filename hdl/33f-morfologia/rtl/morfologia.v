// Umbral y morfología binaria 3x3 en flujo sobre ventana3x3 de 33a.
//   b[i] = (w[i] > umbral): la ventana binaria
//   modo 0 o 3: pix_s = b[4] (solo el umbral, del píxel central)
//   modo 1: erosión, pix_s = AND de los nueve b[i]
//   modo 2: dilatación, pix_s = OR de los nueve b[i]
// El 1 sale como 2^BPP - 1 y el 0 como 0: dos instancias seguidas (con
// cualquier umbral menor que 2^BPP - 1 en la segunda) dan apertura (1 y 2)
// o cierre (2 y 1). Latencia: 4 ciclos. Fuera de la imagen da 0.
module morfologia #(
  parameter ANCHO = 160,
  parameter BPP = 8
) (
  input  wire           clk,
  input  wire           rst,
  input  wire           val_e,
  input  wire           sof_e,
  input  wire [BPP-1:0] pix_e,
  input  wire [BPP-1:0] umbral,
  input  wire [1:0]     modo,
  output reg            val_s,
  output reg            sof_s,
  output reg  [BPP-1:0] pix_s
);
  wire             vv, sv, dv;
  wire [9*BPP-1:0] v;
  ventana3x3 #(.ANCHO(ANCHO), .BPP(BPP)) u_ventana (
    .clk(clk), .rst(rst), .val_e(val_e), .sof_e(sof_e), .pix_e(pix_e),
    .val_s(vv), .sof_s(sv), .dentro(dv), .ventana(v));
  // etapa 3: nueve comparadores con el umbral
  reg [8:0] b;
  reg       v3, s3, d3;
  integer i;
  always @(posedge clk) begin
    for (i = 0; i < 9; i = i + 1)
      b[i] <= v[i*BPP +: BPP] > umbral;
    v3 <= vv & ~rst; s3 <= sv; d3 <= dv;
  end
  // etapa 4: AND (erosión), OR (dilatación) o el central (umbral)
  wire r = (modo == 2'd1) ? &b : (modo == 2'd2) ? |b : b[4];
  always @(posedge clk) begin
    pix_s <= (d3 & r) ? {BPP{1'b1}} : {BPP{1'b0}};
    val_s <= v3 & ~rst;
    sof_s <= s3;
  end
endmodule
