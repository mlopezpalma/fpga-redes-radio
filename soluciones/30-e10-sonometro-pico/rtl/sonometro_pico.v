// Ejercicio 10: sonómetro de 30c con nivel de pico. Además de la media
// de x^2 guarda el máximo de x^2 en la ventana y lo pasa por un segundo
// conversor a dB con el mismo 0 dB (seno de fondo de escala): el pico
// de un seno queda 10 log10(2) = 3,01 dB sobre su nivel (cresta).
module a_db #(
  parameter A = 44,                     // bits de la entrada
  parameter OFS = 41,                   // log2 del fondo de escala
  parameter T = 6,
  parameter F = 8
) (
  input  wire               clk,
  input  wire               rst,
  input  wire [A-1:0]       s,
  input  wire               v,
  output reg  signed [15:0] db,         // 1/16 dB
  output reg                db_val
);
  localparam WE = $clog2(A);
  localparam S  = 16;
  localparam signed [17:0] C = 12330;
  localparam [WE+F:0] OF = OFS << F;
  reg [F-1:0] tab [0:(1<<T)-1];
  initial $readmemh("log2_tabla.hex", tab);
  reg [WE-1:0] e, ec;
  reg [T-1:0]  m;
  reg [A-1:0]  norm;
  reg          v3, v4;
  reg signed [WE+F+1:0] lr;
  integer i;
  always @(*) begin
    ec = 0;
    for (i = 0; i < A; i = i + 1)
      if (s[i]) ec = i;
    norm = s << (A - 1 - ec);
  end
  wire signed [WE+F+19:0] prod = lr * C + (1 <<< (S - 1));
  always @(posedge clk) begin
    v3 <= rst ? 1'b0 : v;
    e  <= ec;
    m  <= norm[A-2 -: T];
    v4 <= rst ? 1'b0 : v3;
    lr <= $signed({2'b00, e, tab[m]}) - $signed({1'b0, OF});
    db_val <= rst ? 1'b0 : v4;
    db     <= prod >>> S;
  end
endmodule

module sonometro_pico #(
  parameter W = 16,
  parameter K = 12
) (
  input  wire                clk,
  input  wire                rst,
  input  wire signed [W-1:0] x,
  input  wire                x_val,
  output wire signed [15:0]  nivel,     // media, 1/16 dB
  output wire signed [15:0]  pico,      // máximo, 1/16 dB
  output wire                nivel_val
);
  localparam A = 2*W + K;
  reg [2*W-1:0] p, mx, pmax;
  reg [A-1:0]   acc, suma;
  reg [K-1:0]   n;
  reg           v1, v2;
  always @(posedge clk) begin
    p  <= x * x;
    v1 <= rst ? 1'b0 : x_val;
    v2 <= 1'b0;
    if (rst) begin
      acc <= 0;  n <= 0;  mx <= 0;
    end else if (v1) begin
      n <= n + 1'b1;
      if (&n) begin
        suma <= acc + p;
        pmax <= (p > mx) ? p : mx;
        acc  <= 0;
        mx   <= 0;
        v2   <= 1'b1;
      end else begin
        acc <= acc + p;
        if (p > mx) mx <= p;
      end
    end
  end
  wire pv;
  a_db #(.A(A), .OFS(K + 2*W - 3)) u_med (
    .clk(clk), .rst(rst), .s(suma), .v(v2), .db(nivel), .db_val(nivel_val));
  a_db #(.A(A), .OFS(2*W - 3)) u_pico (
    .clk(clk), .rst(rst), .s({{K{1'b0}}, pmax}), .v(v2), .db(pico), .db_val(pv));
endmodule
