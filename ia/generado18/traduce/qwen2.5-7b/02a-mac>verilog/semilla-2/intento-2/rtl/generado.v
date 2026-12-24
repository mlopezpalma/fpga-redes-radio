module mac #(
  parameter int WA = 16,
  parameter int WB = 16,
  parameter int WACC = 40
) (
  input wire clk,
  input wire rst,
  input wire en,
  input wire clr,
  input signed [WA-1:0] a,
  input signed [WB-1:0] b,
  output reg signed [WACC-1:0] acc,
  output reg val
);
  reg [WA-1:0] ar;
  reg [WB-1:0] br;
  reg [WA+WB-1:0] p;
  reg en1, clr1, en2, clr2;

  always @(posedge clk) begin
    if (rst) begin
      ar <= 0;
      br <= 0;
      en1 <= 0;
      clr1 <= 0;
      en2 <= 0;
      clr2 <= 0;
      acc <= 0;
      val <= 0;
    end else begin
      ar <= a;
      br <= b;
      en1 <= (rst == 1'b0) ? en : 0;
      clr1 <= clr;
      p <= ar * br;
      en2 <= (rst == 1'b0) ? en1 : 0;
      clr2 <= clr1;
      if (rst) begin
        acc <= 0;
        val <= 0;
      end else if (en2) begin
        if (clr2) begin
          acc <= p[WACC-1:0];
        end else begin
          acc <= acc + p[WACC-1:0];
        end
        val <= en2;
      end
    end
  end
endmodule
