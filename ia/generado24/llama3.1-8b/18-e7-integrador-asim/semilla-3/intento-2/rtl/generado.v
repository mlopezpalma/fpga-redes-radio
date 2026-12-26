module integrador_asim #(parameter W=16, A=20)(
  input clk,
  input rst,
  input x_val,
  input [W-1:0] x,
  input resta,
  output signed [A-1:0] y,
  output sat
);

reg signed [A-1:0] s;
reg signed [A-1:0] y_prev;
reg signed [A-1:0] y_out;

always @(posedge clk) begin
  if (rst) begin
    y <= 0;
    sat <= 0;
  end else begin
    if (x_val) begin
      s = y - x if (resta) ? y + x;
      y <= min(max(s, -(1 << (A-1))), (1 << (A-1)) - 1);
      sat <= (s > (1 << (A-1)) - 1 || s < -(1 << (A-1)));
    end
  end
end

assign y = y_out;

always @(posedge clk) begin
  y_prev <= y;
  y_out <= y;
end

endmodule
