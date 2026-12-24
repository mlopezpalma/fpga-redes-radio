// Máximo 2x2 con paso 2 en flujo, canal a canal (C canales de 8 bits por píxel).
// Una memoria de ANCHO/2 palabras guarda el máximo horizontal de cada pareja de
// columnas de la línea par; en la impar se compara y sale. Una última columna o
// fila impar se descarta. Latencia: 2 ciclos desde el píxel de abajo a la derecha.
module maxpool2 #(
  parameter ANCHO = 26,
  parameter C = 4,
  parameter AW = $clog2(ANCHO)
) (
  input  wire           clk,
  input  wire           rst,
  input  wire           val_e,
  input  wire           sof_e,
  input  wire [8*C-1:0] pix_e,
  output reg            val_s,
  output reg            sof_s,
  output reg  [8*C-1:0] pix_s
);
  localparam MW = ANCHO / 2;
  reg [8*C-1:0] mem [0:MW-1];
`ifndef SYNTHESIS
  integer i;
  initial for (i = 0; i < MW; i = i + 1) mem[i] = 0;
`endif
  function [8*C-1:0] mayor(input [8*C-1:0] a, input [8*C-1:0] b);
    integer n;
    for (n = 0; n < C; n = n + 1)
      mayor[n*8 +: 8] = (a[n*8 +: 8] > b[n*8 +: 8]) ? a[n*8 +: 8] : b[n*8 +: 8];
  endfunction

  reg [AW-1:0]  col;                 // columna del próximo píxel
  reg           impar;               // la línea del próximo píxel es impar
  reg           prim;                // aún no ha salido el primer máximo
  wire [AW-1:0] c_act = sof_e ? {AW{1'b0}} : col;
  wire          f_act = sof_e ? 1'b0 : impar;
  wire          fin_l = (c_act == ANCHO - 1);
  wire          pareja = c_act[0] && (c_act < 2*MW);  // cierra una pareja
  reg [8*C-1:0] izq;                 // píxel de la columna par anterior
  // etapa 1: máximo horizontal; la línea par lo escribe, la impar lo lee
  reg [8*C-1:0] h1, rd;
  reg           v1, s1;
  always @(posedge clk) begin
    v1 <= 1'b0;
    if (val_e) begin
      if (!c_act[0]) izq <= pix_e;
      if (pareja && !f_act) mem[c_act[AW-1:1]] <= mayor(izq, pix_e);
      if (pareja && f_act) begin
        rd <= mem[c_act[AW-1:1]];
        h1 <= mayor(izq, pix_e);
        v1 <= 1'b1;
        s1 <= prim;
        prim <= 1'b0;
      end
      if (sof_e) prim <= 1'b1;            // el píxel (0, 0) nunca cierra un máximo
      col   <= fin_l ? {AW{1'b0}} : c_act + 1'b1;
      impar <= fin_l ? !f_act : f_act;
    end
    if (rst) begin col <= 0; impar <= 1'b0; v1 <= 1'b0; prim <= 1'b0; end
  end
  // etapa 2: máximo vertical
  always @(posedge clk) begin
    if (v1) begin pix_s <= mayor(rd, h1); sof_s <= s1; end
    val_s <= rst ? 1'b0 : v1;
  end
endmodule
