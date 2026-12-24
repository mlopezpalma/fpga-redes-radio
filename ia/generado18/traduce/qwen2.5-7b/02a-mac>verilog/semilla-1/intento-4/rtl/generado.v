module mac #
  (
    parameter WA   = 16,   // bits de a (con signo)
    parameter WB   = 16,   // bits de b (con signo)
    parameter WACC = 40    // bits del acumulador
  )
  (
    input  wire clk,
    input  wire rst,
    input  wire en,
    input  wire clr,
    input  [WA-1:0] a,
    input  [WB-1:0] b,
    output reg [WACC-1:0] acc,
    output reg val
  );

  reg [WA-1:0] ar;
  reg [WB-1:0] br;
  reg [WA+WB-1:0] p;
  reg [WACC-1:0] s = {WACC{1'b0}};
  reg en1, clr1, en2, clr2;

  always @(posedge clk) begin
    if (rst) begin
      ar   <= 0;
      br   <= 0;
      p    <= 0;
      s    <= 0;
      val  <= 0;
      en1  <= 0;
      clr1 <= 0;
      en2  <= 0;
      clr2 <= 0;
    end else begin
      ar   <= a;
      br   <= b;
      en1  <= (rst) ? 0 : en;
      clr1 <= clr;
      p    <= {ar, br};
      en2  <= (rst) ? 0 : en1;
      clr2 <= clr1;

      if (!rst) begin
        s <= 0;
      end else if (en2 & !clr2) begin
        s <= p[WACC-1:WA]; // Tomamos los bits más significativos para el acumulador
      end else if (en2 & clr2) begin
        s <= p[WACC-1:WA] + s; // Sumamos solo los bits más significativos
      end

      val <= (rst) ? 0 : en2;
    end
  end

  assign acc = s;
endmodule
