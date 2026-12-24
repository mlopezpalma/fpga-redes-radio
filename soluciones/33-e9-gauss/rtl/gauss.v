// Suavizado gaussiano 3x3 [1 2 1; 2 4 2; 1 2 1]/16 con redondeo (ejercicio 28.9).
// Reutiliza ventana3x3 de hdl/33a-sobel. Latencia: 4 ciclos. Fuera da 0.
module gauss #(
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
  // etapa 3: esquinas, lados y centro por separado (pesos 1, 2 y 4)
  reg [BPP+1:0] esq, lad;
  reg [BPP-1:0] cen;
  reg           v3, s3, d3;
  always @(posedge clk) begin
    esq <= v[0*BPP +: BPP] + v[2*BPP +: BPP] + v[6*BPP +: BPP] + v[8*BPP +: BPP];
    lad <= v[1*BPP +: BPP] + v[3*BPP +: BPP] + v[5*BPP +: BPP] + v[7*BPP +: BPP];
    cen <= v[4*BPP +: BPP];
    v3 <= vv & ~rst; s3 <= sv; d3 <= dv;
  end
  // etapa 4: suma ponderada, redondeo y división por 16
  wire [BPP+4:0] suma = esq + (lad << 1) + (cen << 2) + 8;
  always @(posedge clk) begin
    pix_s <= d3 ? suma[BPP+3:4] : {BPP{1'b0}};
    val_s <= v3 & ~rst;
    sof_s <= s3;
  end
endmodule
