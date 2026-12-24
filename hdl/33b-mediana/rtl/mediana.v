// Filtro de mediana 3x3 en flujo: ventana de 33a y red de 19 comparadores.
// Latencia: 5 ciclos de val_e a val_s (2 de la ventana y 3 de la red).
// Fuera de la imagen (dentro = 0) da 0. Misma interfaz de flujo que sobel.v.
module mediana #(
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
// compara e intercambia: el menor queda en i y el mayor en j
`define CE(t, x, i, j) \
  if (t[i*BPP +: BPP] > t[j*BPP +: BPP]) begin \
    x = t[i*BPP +: BPP]; t[i*BPP +: BPP] = t[j*BPP +: BPP]; t[j*BPP +: BPP] = x; \
  end
  reg [9*BPP-1:0] ta, tb, tc, r1, r2;
  reg [BPP-1:0]   xa, xb, xc;
  reg [2:0]       val_t, sof_t, den_t;   // validez, sof y dentro de cada etapa
  // capas 1 a 3
  always @* begin
    ta = v;
    `CE(ta, xa, 1, 2) `CE(ta, xa, 4, 5) `CE(ta, xa, 7, 8)
    `CE(ta, xa, 0, 1) `CE(ta, xa, 3, 4) `CE(ta, xa, 6, 7)
    `CE(ta, xa, 1, 2) `CE(ta, xa, 4, 5) `CE(ta, xa, 7, 8)
  end
  always @(posedge clk) r1 <= ta;
  // capas 4 a 6
  always @* begin
    tb = r1;
    `CE(tb, xb, 0, 3) `CE(tb, xb, 5, 8) `CE(tb, xb, 4, 7)
    `CE(tb, xb, 3, 6) `CE(tb, xb, 1, 4) `CE(tb, xb, 2, 5)
    `CE(tb, xb, 4, 7)
  end
  always @(posedge clk) r2 <= tb;
  // capas 7 a 9: solo importa la posición 4
  always @* begin
    tc = r2;
    `CE(tc, xc, 4, 2) `CE(tc, xc, 6, 4) `CE(tc, xc, 4, 2)
  end
  always @(posedge clk) begin
    pix_s <= den_t[1] ? tc[4*BPP +: BPP] : {BPP{1'b0}};
    val_t <= {val_t[1:0], vv & ~rst};
    sof_t <= {sof_t[1:0], sv};
    den_t <= {den_t[1:0], dv};
    val_s <= val_t[1] & ~rst;
    sof_s <= sof_t[1];
  end
`undef CE
endmodule
