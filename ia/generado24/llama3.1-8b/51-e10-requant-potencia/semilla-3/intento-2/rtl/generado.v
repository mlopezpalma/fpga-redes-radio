`default_nettype none

module neurona_pot2 (
  input clk,
  input rst,
  input val,
  input primero,
  input ultimo,
  input signed [BX-1:0] x,
  input signed [BW-1:0] w,
  input signed [WA-1:0] sesgo,
  input [5:0] desp,
  output reg signed [BX-1:0] y,
  output val_sal
);

reg signed [BX-1:0] acc;
reg signed [BX-1:0] t;

always @(posedge clk)
begin
  if (rst)
    begin
      acc <= 0;
      t <= 0;
      y <= 0;
    end
  else if (primero && val)
    begin
      acc <= sesgo;
      t <= acc;
    end
  else if (!ultimo && val)
    begin
      acc <= acc + x * w;
      t <= acc;
    end
  else if (val_sal)
    begin
      y <= min(max((t >> desp) + ((1 << desp) >> 1), 0), (1 << BX) - 1);
    end
end

always @(posedge clk)
begin
  if (!rst && val && primero)
    val_sal <= 1;
  else
    val_sal <= 0;
end

endmodule
