// Generador de patrones de prueba: una etapa de registro entre la
// temporización (x, y) y los codificadores. sel: 0 barras de color,
// 1 rampas x, y y x XOR y, 2 tablero de 32 x 32, 3 borde y rejilla.
module patron #(
  parameter H_ACT = 640, V_ACT = 480, H_POL = 0, V_POL = 0
) (
  input  wire        clk,
  input  wire        rst,
  input  wire [1:0]  sel,
  input  wire        de_i, hs_i, vs_i,
  input  wire [11:0] x, y,
  output reg         de, hs, vs,
  output reg  [7:0]  r, g, b
);
  // barra = cuántos umbrales k·H_ACT/8 ha pasado x (constantes de elaboración)
  integer k;
  reg [2:0] barra;
  always @* begin
    barra = 0;
    for (k = 1; k < 8; k = k + 1)
      if (x >= (k * H_ACT) / 8) barra = k;
  end
  wire raya = x == 0 || x == H_ACT - 1 || y == 0 || y == V_ACT - 1
           || x[4:0] == 0 || y[4:0] == 0;
  wire cuadro = x[5] ^ y[5];

  always @(posedge clk) begin
    if (rst) begin
      {de, r, g, b} <= 0;
      hs <= !H_POL;
      vs <= !V_POL;
    end else begin
      {de, hs, vs} <= {de_i, hs_i, vs_i};
      case (sel)
        2'd0: {r, g, b} <= {{8{~barra[1]}}, {8{~barra[2]}}, {8{~barra[0]}}};
        2'd1: {r, g, b} <= {x[7:0], y[7:0], x[7:0] ^ y[7:0]};
        2'd2: {r, g, b} <= {24{cuadro}};
        default: {r, g, b} <= raya ? 24'hFFFFFF : 24'h000000;
      endcase
    end
  end
endmodule
