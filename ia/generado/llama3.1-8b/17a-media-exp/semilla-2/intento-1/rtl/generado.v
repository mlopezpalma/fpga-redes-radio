module media_exp #(
  parameter W = 16,
  parameter K = 4,
  parameter G = 4
) (
  input clk,
  input rst,
  input signed [W-1:0] x,
  input x_val,
  output reg signed [W+G-1:0] y,
  output reg y_val
);

reg signed [W+G-1:0] acc;
wire v;

always @(posedge clk) begin
  if (rst)
    acc <= 0;
  else if (x_val) begin
    acc <= acc + ((({signed'[W+G][W+G]}(x << G)) - {signed'[W+G-1:0]}) >> K);
    assert((-(1 << ((W-1)-G))) <= acc && acc <= (((1 << (W-1))-1) << G));
  end
end

always @(posedge clk)
  y <= ({signed'[W][W]}(acc + (1 << (G-1)))) >> G;

always @(posedge clk)
  v <= x_val;

reg signed [W+G-1:0] prev_acc;
always @(posedge clk) begin
  if (rst || !v)
    y_val <= 0;
  else
    y_val <= v;
end

initial begin
  prev_acc = 0;
end

always @(posedge clk) begin
  if (!rst && x_val) begin
    prev_acc <= acc;
  end
end

assign y = {signed'[W][W]}(prev_acc + (1 << (G-1))) >> G;

endmodule
