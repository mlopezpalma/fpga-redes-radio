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

always @(posedge clk) begin
  if (rst) begin
    acc <= 0;
    val <= 0;
  end else begin
    if (en) begin
      if (clr) begin
        acc <= a_reg * b_reg;
      end else begin
        acc <= envuelve(acc + a_reg * b_reg, WACC);
      end
    end
  end
end

always @(posedge clk) begin
  if (rst) begin
    a_reg <= 0;
    b_reg <= 0;
  end else begin
    a_reg <= a;
    b_reg <= b;
  end
end

reg [WACC-1:0] producto;

always @(posedge clk) begin
  if (rst) begin
    producto <= 0;
  end else begin
    if (en) begin
      producto <= envuelve(a_reg * b_reg, WACC);
    end
  end
end

assign acc = producto;

initial begin
  val = 0;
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
