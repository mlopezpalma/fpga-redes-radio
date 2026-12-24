// Ventana 3x3 deslizante con dos line buffers en una memoria de 2*BPP bits.
// Interfaz (la reutiliza la convolución del capítulo 55):
//   ANCHO  píxeles por línea; BPP  bits por píxel
//   val_e  hay píxel en pix_e en este ciclo; sof_e  primer píxel de la imagen
//   val_s  hay ventana (LAT = 2 ciclos tras val_e); sof_s  su píxel era sof_e
//   dentro la ventana cae entera en la imagen (fila >= 2 y columna >= 2)
//   ventana  9 píxeles: w[3r+c] en [(3r+c)*BPP +: BPP]; r = 0 es la línea
//          más antigua (y-2), c = 0 la columna más antigua (x-2)
module ventana3x3 #(
  parameter ANCHO = 160,
  parameter BPP = 8,
  parameter AW = $clog2(ANCHO)
) (
  input  wire             clk,
  input  wire             rst,
  input  wire             val_e,
  input  wire             sof_e,
  input  wire [BPP-1:0]   pix_e,
  output reg              val_s,
  output reg              sof_s,
  output reg              dentro,
  output wire [9*BPP-1:0] ventana
);
  reg [2*BPP-1:0] mem [0:ANCHO-1];   // {línea y-2, línea y-1} de cada columna
`ifndef SYNTHESIS
  integer i;
  initial for (i = 0; i < ANCHO; i = i + 1) mem[i] = 0;
`endif
  reg [AW-1:0]    col;               // columna del próximo píxel
  reg [1:0]       fila;              // línea del próximo píxel, saturada en 2
  wire [AW-1:0]   c_act = sof_e ? {AW{1'b0}} : col;
  wire [1:0]      f_act = sof_e ? 2'd0 : fila;
  wire            fin_l = (c_act == ANCHO - 1);
  // etapa 1: lectura de la memoria y registro del píxel
  reg [2*BPP-1:0] rd;
  reg [BPP-1:0]   pix1;
  reg [AW-1:0]    dir1;
  reg             v1, s1, d1;
  always @(posedge clk) begin
    if (val_e) begin
      rd   <= mem[c_act];
      pix1 <= pix_e;
      dir1 <= c_act;
      d1   <= (c_act >= 2) && (f_act == 2'd2);
      s1   <= sof_e;
      col  <= fin_l ? {AW{1'b0}} : c_act + 1'b1;
      fila <= (fin_l && f_act != 2'd2) ? f_act + 1'b1 : f_act;
    end
    v1 <= val_e;
    if (rst) begin
      col <= 0; fila <= 0; v1 <= 1'b0;
    end
  end
  // etapa 2: escritura de la memoria y desplazamiento de la ventana
  reg [BPP-1:0] w0, w1, w2, w3, w4, w5, w6, w7, w8;
  always @(posedge clk) begin
    if (v1) begin
      mem[dir1] <= {rd[BPP-1:0], pix1};
      w0 <= w1; w1 <= w2; w2 <= rd[2*BPP-1:BPP];   // línea y-2
      w3 <= w4; w4 <= w5; w5 <= rd[BPP-1:0];       // línea y-1
      w6 <= w7; w7 <= w8; w8 <= pix1;              // línea y
      dentro <= d1;
      sof_s  <= s1;
    end
    val_s <= v1;
    if (rst) val_s <= 1'b0;
  end
  assign ventana = {w8, w7, w6, w5, w4, w3, w2, w1, w0};
endmodule
