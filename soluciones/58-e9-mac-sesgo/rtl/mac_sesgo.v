// 58a con sesgo: acc = sesgo + Σ a·w en cada canal. Dos productos INT8
// con un solo multiplicador (empaquetado de
// AMD WP486): k = w1*2^18 + w2, p = k*a. El DSP acumula grupos de G
// productos; cada grupo se separa en dos sumas que van a dos acumuladores
// anchos. Al final, requantización por 2^desp con redondeo, saturación a
// 8 bits con signo y ReLU opcional. Un trío (a, w1, w2) por ciclo.
module mac_sesgo #(
  parameter NLOG = 10,                 // hasta 2^NLOG productos por salida
  parameter G    = 7,                  // productos por grupo (7 como máximo)
  parameter WA   = 17 + NLOG           // un bit más por el sesgo
) (
  input  wire                 clk,
  input  wire                 rst,
  input  wire                 val,      // hay un trío (a, w1, w2)
  input  wire                 primero,  // primer trío del producto escalar
  input  wire                 ultimo,   // último trío: salen y1 e y2
  input  wire signed    [7:0] a,        // activación compartida
  input  wire signed    [7:0] w1,       // peso del canal 1
  input  wire signed    [7:0] w2,       // peso del canal 2
  input  wire signed [WA-1:0] sesgo1,   // se lee con primero
  input  wire signed [WA-1:0] sesgo2,
  input  wire           [4:0] desp,     // requantización: 2^-desp
  input  wire                 relu,
  output reg  signed    [7:0] y1,
  output reg  signed    [7:0] y2,
  output reg  signed [WA-1:0] acc1,
  output reg  signed [WA-1:0] acc2,
  output reg                  val_sal
);
  // etapa 1: registros de entrada (los A, B y D del DSP)
  reg signed [7:0] a1, w11, w21;
  reg              v1, pr1, ul1;
  reg signed [WA-1:0] b11, b21, b12, b22, b13, b23;   // el sesgo viaja
  always @(posedge clk) begin
    a1 <= a; w11 <= w1; w21 <= w2;
    b11 <= sesgo1; b21 <= sesgo2;
    pr1 <= primero; ul1 <= ultimo;
    v1  <= rst ? 1'b0 : val;
  end

  // etapa 2: presumador y producto de 27 x 8 bits
  wire signed [26:0] k = {w11[7], w11, 18'b0} + {{19{w21[7]}}, w21};
  reg  signed [34:0] p2;
  reg                v2, pr2, ul2;
  always @(posedge clk) begin
    p2  <= k * a1;
    b12 <= b11; b22 <= b21;
    pr2 <= pr1; ul2 <= ul1;
    v2  <= rst ? 1'b0 : v1;
  end

  // etapa 3: acumulador del DSP, por grupos de G productos
  reg signed [35:0] sp;               // suma empaquetada
  reg         [2:0] c;               // productos ya sumados en el grupo
  reg               pd3, cg3, ul3;   // grupo inicial, grupo cerrado, último
  always @(posedge clk) begin
    if (v2) begin
      sp  <= ((c == 3'd0) ? 36'sd0 : sp) + p2;   // así cabe en un DSP
      if (c == 3'd0) begin pd3 <= pr2; b13 <= b12; b23 <= b22; end
      c   <= (ul2 || c == G - 1) ? 3'd0 : c + 3'd1;
      ul3 <= ul2;
    end
    cg3 <= v2 && (ul2 || c == G - 1);
    if (rst) begin c <= 3'd0; cg3 <= 1'b0; end
  end

  // etapa 4: separar las dos sumas y acumularlas en WA bits
  wire signed [17:0] s2 = sp[17:0];
  wire signed [18:0] s1 = {sp[35], sp[35:18]} + sp[17];
  reg signed [WA-1:0] t1, t2;
  reg                 fin4;
  always @(posedge clk) begin
    if (cg3) begin
      t1 <= (pd3 ? b13 : t1) + s1;     // el primer grupo parte del sesgo
      t2 <= (pd3 ? b23 : t2) + s2;
    end
    fin4 <= rst ? 1'b0 : (cg3 && ul3);
  end

  // etapa 5: requantización, saturación y ReLU (WR bits: cabe 2^30)
  localparam WR = (WA > 31 ? WA : 31) + 2;
  wire signed [WR-1:0] rnd = (desp == 5'd0) ? 0 : 1 << (desp - 5'd1);
  wire signed [WR-1:0] u1 = t1 + rnd;     // t1 con signo: se extiende
  wire signed [WR-1:0] u2 = t2 + rnd;
  wire signed [WR-1:0] r1 = u1 >>> desp;
  wire signed [WR-1:0] r2 = u2 >>> desp;
  function [7:0] recorta(input signed [WR-1:0] r, input rl);
    if (r[WR-1] && rl)                 recorta = 8'sd0;
    else if (!r[WR-1] && |r[WR-2:7])   recorta = 8'sd127;
    else if (r[WR-1] && ~&r[WR-2:7])   recorta = -8'sd128;
    else                               recorta = r[7:0];
  endfunction
  always @(posedge clk) begin
    if (fin4) begin
      y1 <= recorta(r1, relu);
      y2 <= recorta(r2, relu);
      acc1 <= t1; acc2 <= t2;
    end
    val_sal <= rst ? 1'b0 : fin4;
  end
endmodule
