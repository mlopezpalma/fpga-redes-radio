module mac (
  input  wire clk,
  input  wire rst,
  input  wire en,
  input  wire clr,
  input  wire signed [WA-1:0] a,
  input  wire signed [WB-1:0] b,
  output reg signed [WACC-1:0] acc,
  output reg val
);

parameter WA = 16;   // bits de a (con signo)
parameter WB = 16;   // bits de b (con signo)
parameter WACC = 40; // bits del acumulador

reg signed [WA-1:0] ar;
reg signed [WB-1:0] br;
reg signed [WA+WB-1:0] p;
reg signed [WACC-1:0] s;

wire en1, en2;
wire clr1, clr2;

initial begin
  $readmemh("mac.hex", acc);
end

always @(posedge clk) begin
  if (rst == 1'b1) begin
    ar <= a;
    br <= b;
    en1 <= 0;
    clr1 <= clr;
    p <= {WA{1'b0}};
    s <= WACC{1'b0};
    val <= 0;
  end else if (en == 1'b1) begin
    ar <= a;
    br <= b;
    en1 <= 1'b1;
    clr1 <= clr;
    p <= ar * br;
    en2 <= 0;
    clr2 <= clr;
  end else begin
    if (rst == 1'b1) begin
      ar <= a;
      br <= b;
      en1 <= 0;
      clr1 <= clr;
      p <= {WA{1'b0}};
      s <= WACC{1'b0};
      val <= 0;
    end else if (en2 == 1'b1) begin
      if (clr2 == 1'b1) begin
        s <= p[WACC-1:WACC-WB];
      end else begin
        s <= {{WA{1'b0}}, s[WACC-1:WACC-WB]};
      end
    end
    ar <= a;
    br <= b;
    en1 <= en1;
    clr1 <= clr1;
  end

  val <= en2;
  acc <= s;
endmodule
