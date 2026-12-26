module mac(
  input clk,
  input rst,
  input en,
  input clr,
  input signed [17:0] a,
  input signed [17:0] b,
  output reg signed [47:0] acc,
  output reg val
);

reg [17:0] r_a, r_b;
wire [35:0] producto;

assign producto = {a[17], b[17], a, b};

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
    acc <= {r_a * r_b, 35'ha00000000};
end

always @(posedge clk) begin
  if (rst)
    val <= 0;
  else if (rst == 0)
    val <= en;
end

assign producto = {a[17], b[17], a, b};

always @(*)
begin
  if (en && clr)
    acc <= {r_a * r_b};
end

endmodule
