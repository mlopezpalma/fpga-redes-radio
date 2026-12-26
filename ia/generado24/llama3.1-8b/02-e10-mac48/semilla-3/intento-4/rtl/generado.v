module mac(
  input  clk,
  input  rst_n,
  input  en,
  input  clr,
  input signed [17:0] a,
  input signed [17:0] b,
  output reg signed [47:0] acc,
  output reg val
);

reg [17:0] a_reg, b_reg;
reg [35:0] producto;

always @(posedge clk) begin
  if (rst_n == 1'b0) begin
    a_reg <= 0;
    b_reg <= 0;
    producto <= 0;
    acc <= 0;
    val <= 0;
  end else begin
    a_reg <= a;
    b_reg <= b;
    if (en && !clr) begin
      producto <= {a_reg, b_reg};
    end
    if (en) begin
      if (!clr) begin
        acc <= -acc + producto[35:0];
      end else begin
        acc <= envuelve(acc + producto[35:0] << 1, 48);
      end
    end
    val <= en;
  end
end

function [47:0] envuelve(v, bits);
  v = v & ((1 << bits) - 1);
  if (v >> (bits-1)) begin
    return v - (1 << bits);
  end else begin
    return v;
  end
endfunction

endmodule
