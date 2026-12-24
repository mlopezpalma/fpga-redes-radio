// Solución 46.10: la neurona de 51a con M = 2^-desp (sin m0 ni producto
// de requantización). Latencia 4: se pierde la etapa del multiplicador.
module neurona_pot2 #(
  parameter BX   = 8,
  parameter BW   = 8,
  parameter NLOG = 8,
  parameter WA   = BX + BW + NLOG + 1
) (
  input  wire                 clk,
  input  wire                 rst,
  input  wire                 val,
  input  wire                 primero,
  input  wire                 ultimo,
  input  wire        [BX-1:0] x,
  input  wire signed [BW-1:0] w,
  input  wire signed [WA-1:0] sesgo,
  input  wire          [5:0]  desp,     // 1 a 63
  output reg         [BX-1:0] y,
  output reg                  val_sal
);
  localparam [BX-1:0] YMAX = {BX{1'b1}};

  reg signed [BX+BW:0] p;
  reg signed [WA-1:0]  b1, acc, t;
  reg                  v1, pr1, ul1, fin2, v3;
  always @(posedge clk) begin
    // etapa 1: producto x*w y sesgo
    p   <= $signed({1'b0, x}) * w;
    pr1 <= primero;
    ul1 <= ultimo;
    if (val && primero) b1 <= sesgo;
    // etapa 2: acumulador
    if (v1) acc <= (pr1 ? b1 : acc) + p;
    // etapa 3: desplazamiento de desp - 1 bits
    if (fin2) t <= acc >>> (desp - 6'd1);
    v1   <= rst ? 1'b0 : val;
    fin2 <= rst ? 1'b0 : (v1 && ul1);
    v3   <= rst ? 1'b0 : fin2;
    val_sal <= rst ? 1'b0 : v3;
  end

  // etapa 4: redondeo, ReLU y saturación
  wire signed [WA-1:0] r = (t + 1) >>> 1;
  always @(posedge clk)
    if (v3) y <= r[WA-1] ? {BX{1'b0}} : (|r[WA-2:BX]) ? YMAX : r[BX-1:0];
endmodule
