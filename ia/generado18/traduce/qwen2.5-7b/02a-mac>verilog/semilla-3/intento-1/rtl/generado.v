module mac #(
  parameter WA   = 16,   // bits de a (con signo)
  parameter WB   = 16,   // bits de b (con signo)
  parameter WACC = 40    // bits del acumulador
) (
  input  clk,
  input  rst,
  input  en,
  input  clr,
  input  [WA-1:0] a,
  input  [WB-1:0] b,
  output [WACC-1:0] acc,
  output val
);
  reg [WA-1:0] ar;
  reg [WB-1:0] br;
  reg [WA+WB-1:0] p;
  wire signed [WACC-1:0] s = $signed({{WACC-WA{ar[Wa-1]}}, ar}) * $signed({{WACC-WB{br[WB-1]}}, br});
  reg en1, clr1, en2, clr2;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      ar <= 0;
      br <= 0;
      p <= 0;
      s <= 0;
      en1 <= 0;
      clr1 <= 0;
      en2 <= 0;
      clr2 <= 0;
    end else begin
      ar <= a;
      br <= b;
      en1 <= (rst == 0) ? en : 0;
      clr1 <= clr;
      p <= {WACC-WA{ar[WA-1]}} & ar * {WACC-WB{br[WB-1]}} & br;
      en2 <= (rst == 0) ? en1 : 0;
      clr2 <= clr1;
    end
  end

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      s <= 0;
    end else if (en2) begin
      if (clr2) begin
        s <= p[39:0];
      end else begin
        s <= s + p[39:0];
      end
    end
  end

  assign val = (rst == 0) ? en2 : 0;
  assign acc = s;
endmodule
