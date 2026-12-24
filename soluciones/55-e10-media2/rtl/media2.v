// Media 2x2 con paso 2 en flujo (ejercicio 10 del capítulo 55), con la interfaz
// de maxpool2 de 55a: cada canal sale como (a + b + c + d + 2) >> 2.
// La memoria guarda la suma horizontal (9 bits por canal) de cada pareja de
// columnas de la línea par; en la impar se suma la vertical y sale.
module media2 #(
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
  reg [9*C-1:0] mem [0:MW-1];
`ifndef SYNTHESIS
  integer i;
  initial for (i = 0; i < MW; i = i + 1) mem[i] = 0;
`endif
  function [9*C-1:0] suma_h(input [8*C-1:0] a, input [8*C-1:0] b);
    integer n;
    for (n = 0; n < C; n = n + 1)
      suma_h[n*9 +: 9] = a[n*8 +: 8] + b[n*8 +: 8];
  endfunction
  function [8*C-1:0] media(input [9*C-1:0] a, input [9*C-1:0] b);
    integer n;
    reg [10:0] s;
    for (n = 0; n < C; n = n + 1) begin
      s = a[n*9 +: 9] + b[n*9 +: 9] + 11'd2;
      media[n*8 +: 8] = s[9:2];
    end
  endfunction

  reg [AW-1:0]  col;
  reg           impar, prim;
  wire [AW-1:0] c_act = sof_e ? {AW{1'b0}} : col;
  wire          f_act = sof_e ? 1'b0 : impar;
  wire          fin_l = (c_act == ANCHO - 1);
  wire          pareja = c_act[0] && (c_act < 2*MW);
  reg [8*C-1:0] izq;
  reg [9*C-1:0] h1, rd;
  reg           v1, s1;
  always @(posedge clk) begin
    v1 <= 1'b0;
    if (val_e) begin
      if (!c_act[0]) izq <= pix_e;
      if (pareja && !f_act) mem[c_act[AW-1:1]] <= suma_h(izq, pix_e);
      if (pareja && f_act) begin
        rd <= mem[c_act[AW-1:1]];
        h1 <= suma_h(izq, pix_e);
        v1 <= 1'b1;
        s1 <= prim;
        prim <= 1'b0;
      end
      if (sof_e) prim <= 1'b1;
      col   <= fin_l ? {AW{1'b0}} : c_act + 1'b1;
      impar <= fin_l ? !f_act : f_act;
    end
    if (rst) begin col <= 0; impar <= 1'b0; v1 <= 1'b0; prim <= 1'b0; end
  end
  always @(posedge clk) begin
    if (v1) begin pix_s <= media(rd, h1); sof_s <= s1; end
    val_s <= rst ? 1'b0 : v1;
  end
endmodule
