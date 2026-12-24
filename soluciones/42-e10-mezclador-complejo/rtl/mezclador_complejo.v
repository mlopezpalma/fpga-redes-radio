// Mezclador complejo (ejercicio 10 del cap. 42): (xi + j·xq)·e^(−jθ).
// yi = xi·cos + xq·sen,  yq = xq·cos − xi·sen;  cuatro productos, W + 1 bits.
module mezclador_complejo #(
  parameter W = 12
) (
  input  wire                clk,
  input  wire                rst,
  input  wire [31:0]         fcw,
  input  wire signed [W-1:0] xi,
  input  wire signed [W-1:0] xq,
  output reg  signed [W:0]   yi,
  output reg  signed [W:0]   yq
);
  localparam A = 16, R = A - 1;
  wire signed [A-1:0] seno, coseno;
  nco #(.N(32), .P(12), .A(A)) lo (
    .clk(clk), .rst(rst), .fcw(fcw), .seno(seno), .coseno(coseno));

  reg signed [W-1:0] id1, id2, id3, id4, qd1, qd2, qd3, qd4;
  always @(posedge clk) begin
    id1 <= xi;  id2 <= id1;  id3 <= id2;  id4 <= id3;
    qd1 <= xq;  qd2 <= qd1;  qd3 <= qd2;  qd4 <= qd3;
  end

  reg signed [W+A-1:0] p1, p2, p3, p4;      // cuatro DSP
  always @(posedge clk) begin
    p1 <= id4 * coseno;  p2 <= qd4 * seno;
    p3 <= qd4 * coseno;  p4 <= id4 * seno;
  end

  wire signed [W+A+1:0] si = p1 + p2 + (1 <<< (R-1));
  wire signed [W+A+1:0] sq = p3 - p4 + (1 <<< (R-1));
  always @(posedge clk) begin
    yi <= si >>> R;
    yq <= sq >>> R;
  end
endmodule
