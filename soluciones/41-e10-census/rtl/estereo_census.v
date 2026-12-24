// Solución del ejercicio 36.10: disparidad con la transformada census 3x3.
// Cada píxel se describe con 8 bits: vecino < centro. El coste de d es la
// distancia de Hamming entre el código izquierdo en x y el derecho en x-d.
// Misma interfaz y misma regla de «dentro» que 41a; coste de 0 a 8.
// Latencia: 5 + log2(D) ciclos.
module estereo_census #(
  parameter ANCHO = 160,
  parameter D     = 16,
  parameter DW    = $clog2(D)
) (
  input  wire          clk,
  input  wire          rst,
  input  wire          val_e,
  input  wire          sof_e,
  input  wire [7:0]    izq_e,
  input  wire [7:0]    der_e,
  output reg           val_s,
  output reg           sof_s,
  output reg           dentro_s,
  output reg  [DW-1:0] disp_s,
  output reg  [3:0]    coste_s
);
  localparam E = 4 + DW;
  wire           vv, sv, dv;
  wire [9*16-1:0] w;
  ventana3x3 #(.ANCHO(ANCHO), .BPP(16)) u_ventana (
    .clk(clk), .rst(rst), .val_e(val_e), .sof_e(sof_e),
    .pix_e({der_e, izq_e}), .val_s(vv), .sof_s(sv), .dentro(dv),
    .ventana(w));
  // código census de la imagen h (0 izquierda, 1 derecha)
  function [7:0] census(input [9*16-1:0] v, input integer h);
    integer j, n;
    begin
      n = 0;
      for (j = 0; j < 9; j = j + 1)
        if (j != 4) begin
          census[n] = v[16*j+8*h +: 8] < v[16*4+8*h +: 8];
          n = n + 1;
        end
    end
  endfunction
  integer i;
  // etapa 1: los dos códigos
  reg [7:0]    cl, cr;
  reg [DW-1:0] run;
  reg          v1, s1, k1;
  always @(posedge clk) begin
    if (vv) begin
      cl <= census(w, 0);
      cr <= census(w, 1);
      k1 <= dv && (run == D - 1);
      run <= !dv ? 0 : (run == D - 1) ? run : run + 1'b1;
      s1 <= sv;
    end
    v1 <= vv & ~rst;
    if (rst) run <= 0;
  end
  // etapa 2: historia de códigos derechos y distancias de Hamming (hojas)
  reg  [8*D-1:0]   hist;
  wire [8*D-1:0]   cd = {hist[8*(D-1)-1:0], cr};
  reg  [E*2*D-1:0] t;
  reg  [7:0]       x;
  reg  [3:0]       h;
  reg  [DW-1:0]    idx;
  reg              v2, s2, k2;
  always @(posedge clk) begin
    if (v1) begin
      hist <= cd;
      for (i = 0; i < D; i = i + 1) begin
        x = cl ^ cd[8*i +: 8];
        h = x[0] + x[1] + x[2] + x[3] + x[4] + x[5] + x[6] + x[7];
        idx = i;
        t[(D+i)*E +: E] <= {h, idx};
      end
      s2 <= s1; k2 <= k1;
    end
    v2 <= v1 & ~rst;
  end
  // árbol del mínimo, como en 41a
  always @(posedge clk)
    for (i = 1; i < D; i = i + 1)
      t[i*E +: E] <= (t[(2*i+1)*E+DW +: 4] < t[2*i*E+DW +: 4])
                     ? t[(2*i+1)*E +: E] : t[2*i*E +: E];
  reg [DW-1:0] fv, fs, fk;
  always @(posedge clk) begin
    fv <= {fv[DW-2:0], v2 & ~rst};
    fs <= {fs[DW-2:0], s2};
    fk <= {fk[DW-2:0], k2};
    if (rst) fv <= 0;
  end
  always @(posedge clk) begin
    val_s    <= fv[DW-1] & ~rst;
    sof_s    <= fs[DW-1];
    dentro_s <= fk[DW-1];
    disp_s   <= fk[DW-1] ? t[E +: DW] : {DW{1'b0}};
    coste_s  <= fk[DW-1] ? t[E+DW +: 4] : 4'd0;
  end
endmodule
