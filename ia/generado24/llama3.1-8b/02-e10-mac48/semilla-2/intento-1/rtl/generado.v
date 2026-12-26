module mac(
  input clk,
  input rst,
  input en,
  input clr,
  input signed [WA-1:0] a,
  input signed [WB-1:0] b,
  output reg signed [WACC-1:0] acc,
  output reg val
);

reg [WA-1:0] r_a, r_b;
wire [WA+WB-2:0] producto;

assign producto = {a, b};

always @(posedge clk) begin
  if (rst)
    r_a <= 0;
  else if (en && !clr)
    r_a <= a;
end

always @(posedge clk) begin
  if (rst)
    r_b <= 0;
  else if (en && !clr)
    r_b <= b;
end

always @(posedge clk) begin
  if (rst || (!en && !clr))
    acc <= 0;
  else if (en && clr)
    acc <= {r_a * r_b, WA+WB-1};
end

always @(posedge clk) begin
  if (rst)
    val <= 0;
  else if (rst == 0)
    val <= en;
end

endmodule
