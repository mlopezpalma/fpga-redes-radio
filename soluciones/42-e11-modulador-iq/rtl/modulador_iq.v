// Modulador IQ (ejercicio 11 del cap. 42): sube (i, q) a una portadora digital.
// y = i·cos θ − q·sen θ = Re{(i + j·q)·e^(jθ)}, redondeado a W + 1 bits.
module modulador_iq #(
  parameter W = 12
) (
  input  wire                clk,
  input  wire                rst,
  input  wire [31:0]         fcw,
  input  wire signed [W-1:0] i,
  input  wire signed [W-1:0] q,
  output reg  signed [W:0]   y
);
  localparam A = 16, R = A - 1;
  wire signed [A-1:0] seno, coseno;
  nco #(.N(32), .P(12), .A(A)) lo (
    .clk(clk), .rst(rst), .fcw(fcw), .seno(seno), .coseno(coseno));

  reg signed [W-1:0] id1, id2, id3, id4, qd1, qd2, qd3, qd4;
  always @(posedge clk) begin
    id1 <= i;  id2 <= id1;  id3 <= id2;  id4 <= id3;
    qd1 <= q;  qd2 <= qd1;  qd3 <= qd2;  qd4 <= qd3;
  end

  reg signed [W+A-1:0] pc, ps;              // dos DSP
  always @(posedge clk) begin
    pc <= id4 * coseno;
    ps <= qd4 * seno;
  end

  wire signed [W+A+1:0] s = pc - ps + (1 <<< (R-1));
  always @(posedge clk)
    y <= s >>> R;
endmodule
