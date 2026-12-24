// Clarke y Park de las corrientes de un motor trifásico.
// Clarke multiplica ya por K, la ganancia del CORDIC; Park es el CORDIC de
// 43b (hdl/43b-cordic/rtl/cordic.v, sin copiar) girando −theta.
module clarke_park #(
  parameter W    = 16,     // bits de ia, ib y theta (2^W = una vuelta)
  parameter ITER = 16,     // etapas del CORDIC
  parameter G    = 4,      // bits de guarda del CORDIC
  parameter CK   = 39797,  // K·2^16 (lo calcula modelo.py)
  parameter CB   = 22977   // K/√3·2^16
) (
  input  wire                clk,
  input  wire                rst,
  input  wire                val_ent,
  input  wire signed [W-1:0] ia,      // corriente de la fase a
  input  wire signed [W-1:0] ib,      // corriente de la fase b
  input  wire        [W-1:0] theta,   // ángulo eléctrico del rotor
  output wire                val_sal,
  output wire signed [W+1:0] id,      // corriente de flujo
  output wire signed [W+1:0] iq       // corriente de par
);
  localparam signed [17:0] KA = CK;
  localparam signed [17:0] KB = CB;
  localparam MAXV = (1 << (W - 1)) - 1;

  // etapa 1: K·ia y K/√3·(ia + 2·ib), dos productos por constante
  wire signed [W+1:0] s = ia + (ib <<< 1);
  reg  signed [W+17:0] pa;
  reg  signed [W+19:0] pb;
  reg         [W-1:0]  th1;
  reg                  v1;
  always @(posedge clk) begin
    pa  <= ia * KA;
    pb  <= s * KB;
    th1 <= theta;
    v1  <= rst ? 1'b0 : val_ent;
  end

  // etapa 2: redondeo, saturación a W bits y ángulo −theta
  wire signed [W+1:0] ra = (pa + (1 << 15)) >>> 16;
  wire signed [W+3:0] rb = (pb + (1 << 15)) >>> 16;
  reg  signed [W-1:0] xa, yb;
  reg         [W-1:0] z2;
  reg                 v2;
  always @(posedge clk) begin
    xa <= (ra > MAXV) ? MAXV : (ra < -MAXV - 1) ? -MAXV - 1 : ra[W-1:0];
    yb <= (rb > MAXV) ? MAXV : (rb < -MAXV - 1) ? -MAXV - 1 : rb[W-1:0];
    z2 <= -th1;
    v2 <= rst ? 1'b0 : v1;
  end

  // Park: girar (K·iα, K·iβ) el ángulo −theta
  wire signed [W-1:0] zr;   // ángulo residual, no se usa
  cordic #(.W(W), .ITER(ITER), .G(G)) park (
    .clk(clk), .rst(rst), .val_ent(v2),
    .x_ent(xa), .y_ent(yb), .z_ent(z2),
    .val_sal(val_sal), .x_sal(id), .y_sal(iq), .z_sal(zr));
endmodule
