`default_nettype none

module neurona_pot2 (
  input clk,
  input rst,
  input val,
  input primero,
  input ultimo,
  input signed [7:0] x, // BX = 8
  input signed [7:0] w, // BW = 8
  input signed [15:0] sesgo, // WA = 16
  input [5:0] desp,
  output reg signed [7:0] y,
  output reg val_sal
);

reg signed [7:0] acc;
reg signed [7:0] t;

always @(posedge clk)
begin
  if (rst)
    begin
      acc <= 0;
      t <= 0;
      y <= 0;
      val_sal <= 0;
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
      y <= $signed(min(max($signed((t >> desp) + ((1 << desp) >> 1)), 0), (1 << 8) - 1));
    end
end

always @(posedge clk)
begin
  if (!rst && val && primero)
    val_sal <= 1;
  else
    val_sal <= 0;
end

function int signed [7:0] min(int signed [7:0] a, int signed [7:0] b);
  return (a < b) ? a : b;
endfunction

endmodule
