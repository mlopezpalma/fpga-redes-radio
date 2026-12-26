module integrador_asim(
  input clk,
  input rst_sync,
  input signed [W-1:0] x,
  input x_val,
  input resta,
  output reg signed [A-1:0] y,
  output reg sat
);

reg [W-1:0] s;
wire x_new;

always @(posedge clk)
begin
  if (rst_sync)
    begin
      y <= 0;
      sat <= 0;
    end
  else if (x_val)
    begin
      if (resta)
        s = y - x;
      else
        s = y + x;
      y <= ((s >= -(1 << (A-1))) && (s <= (1 << (A-1)) - 1)) ? s : ((s > (1 << (A-1)) - 1) ? (1 << (A-1)) - 1 : -(1 << (A-1)));
      sat <= ((s > (1 << (A-1)) - 1) || (s < -(1 << (A-1))));
    end
end

endmodule
