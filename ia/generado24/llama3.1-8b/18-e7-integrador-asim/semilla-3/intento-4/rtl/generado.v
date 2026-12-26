module integrador_asim #(parameter W=16, A=20)(
  input clk,
  input rst,
  input x_val,
  input [W-1:0] x,
  input resta,
  output reg signed [A-1:0] y_out,
  output reg sat_out
);

reg signed [A-1:0] s;
reg signed [A-1:0] y_prev;

always @(posedge clk) begin
  if (rst) begin
    y_out <= 0;
    sat_out <= 0;
  end else begin
    if (x_val) begin
      if (resta)
        s = y_out - x;
      else
        s = y_out + x;
      y_out <= min(max(s, -(1 << (A-1))), (1 << (A-1)) - 1);
      sat_out <= ((s > (1 << (A-1)) - 1) || (s < -(1 << (A-1))));
    end
  end
end

always @(posedge clk) begin
  y_prev <= y_out;
end

assign y = y_prev;

endmodule
