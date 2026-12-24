module mac(
  input wire clk,
  input wire rst,
  input wire [WA-1:0] a,
  input wire [WB-1:0] b,
  input wire clr,
  input wire en,
  output reg signed [WACC-1:0] acc,
  output reg val
);

reg signed [WA-1:0] a_reg;
reg signed [WB-1:0] b_reg;

function reg [WACC-1:0] envuelve(v, bits);
  v = v & ((1 << bits) - 1);
  return (v + (1 << bits)) if (v >> (bits - 1)) else v;
endfunction

reg [WACC-1:0] producto;

always @(posedge clk) begin
  if (rst) begin
    acc <= 0;
    val <= 0;
    a_reg <= 0;
    b_reg <= 0;
    producto <= 0;
  end else begin
    if (en) begin
      a_reg <= a;
      b_reg <= b;
      if (clr) begin
        acc <= a_reg * b_reg;
      end else begin
        producto <= envuelve(a_reg * b_reg, WACC);
        acc <= acc + producto;
      end
    end
  end
end

always @(posedge clk) begin
  if (rst) begin
    val <= 0;
  end else begin
    if (en && !clr) begin
      val <= 1'b1;
    end
  end
end

endmodule
