// Neurona cuantizada: MAC de BX x BW bits, requantización con m0 y desp,
// y ReLU con saturación a BX bits. Un par (x, w) por ciclo, sin huecos
// obligatorios; primero carga el sesgo y ultimo cierra la neurona.
module neurona #(
  parameter BX   = 8,                  // bits de x y de y (sin signo)
  parameter BW   = 8,                  // bits de w (con signo)
  parameter NLOG = 8,                  // hasta 2^NLOG entradas por neurona
  parameter BM   = 16,                 // bits de m0 (sin signo)
  parameter WA   = BX + BW + NLOG + 1  // acumulador: nunca desborda
) (
  input  wire                 clk,
  input  wire                 rst,
  input  wire                 val,      // hay un par (x, w)
  input  wire                 primero,  // primer par: acc = sesgo + x*w
  input  wire                 ultimo,   // último par: sale y
  input  wire        [BX-1:0] x,
  input  wire signed [BW-1:0] w,
  input  wire signed [WA-1:0] sesgo,
  input  wire        [BM-1:0] m0,       // M = m0 * 2^-desp
  input  wire          [5:0]  desp,     // 1 a 63
  output reg         [BX-1:0] y,
  output reg                  val_sal
);
  localparam WP = WA + BM + 1;          // producto acc * m0
  localparam [BX-1:0] YMAX = {BX{1'b1}};

  // etapa 1: producto x*w (un DSP) y sesgo
  reg signed [BX+BW:0] p;
  reg signed [WA-1:0]  b1;
  reg                  v1, pr1, ul1;
  always @(posedge clk) begin
    p   <= $signed({1'b0, x}) * w;
    pr1 <= primero;
    ul1 <= ultimo;
    if (val && primero) b1 <= sesgo;
    v1  <= rst ? 1'b0 : val;
  end

  // etapa 2: acumulador de WA bits
  reg signed [WA-1:0] acc;
  reg                 fin2;
  always @(posedge clk) begin
    if (v1) acc <= (pr1 ? b1 : acc) + p;
    fin2 <= rst ? 1'b0 : (v1 && ul1);
  end

  // etapa 3: producto por m0 (requantización)
  reg signed [WP-1:0] prod;
  reg                 v3;
  always @(posedge clk) begin
    if (fin2) prod <= acc * $signed({1'b0, m0});
    v3 <= rst ? 1'b0 : fin2;
  end

  // etapa 4: desplazamiento aritmético de desp - 1 bits
  reg signed [WP-1:0] t;
  reg                 v4;
  always @(posedge clk) begin
    if (v3) t <= prod >>> (desp - 6'd1);
    v4 <= rst ? 1'b0 : v3;
  end

  // etapa 5: redondeo (+1 y un bit más), ReLU y saturación
  wire signed [WP-1:0] r = (t + 1) >>> 1;
  always @(posedge clk) begin
    if (v4)
      y <= r[WP-1] ? {BX{1'b0}} : (|r[WP-2:BX]) ? YMAX : r[BX-1:0];
    val_sal <= rst ? 1'b0 : v4;
  end
endmodule
