module mac (
  input clk,
  input rst,
  input en,
  input clr,
  input signed [WA-1:0] a,
  input signed [WB-1:0] b,
  output signed [WACC-1:0] acc,
  output logic val
);

parameter WA = 16;   // bits de a (con signo)
parameter WB = 16;   // bits de b (con signo)
parameter WACC = 40; // bits del acumulador

reg signed [WA-1:0] ar;
reg signed [WB-1:0] br;
reg signed [(WA+WB)-1:0] p;
reg signed [WACC-1:0] s;
reg logic en1, en2;
reg logic clr1, clr2;

always @(posedge clk)
begin
  if (rst == 1) begin
    ar   <= '0;
    br   <= '0;
    en1  <= 1'b0;
    clr1 <= 1'b0;
    p    <= '0;
    en2  <= 1'b0;
    clr2 <= 1'b0;
    s    <= {WACC{1'b0}};
    val  <= 1'b0;
  end
  else begin
    // etapa 1: registros de entrada
    ar   <= a;
    br   <= b;
    en1  <= (en && ~rst);
    clr1 <= clr;

    // etapa 2: producto
    p    <= ar * br;
    en2  <= (en1 && ~rst) || (~rst && en1);
    clr2 <= clr1;

    // etapa 3: acumulador
    if (rst == 0) begin
      if (en2 == 1'b1) begin
        if (clr2 == 1'b1) begin
          s <= signed[WACC-1:0]('0);
        end else begin
          s <= s + signed[WACC-1:0](p);
        end
      end
    end

    val <= (en2 && ~rst);
  end
end

assign acc = s;

initial begin
  $readmemh("tabla.hex", tabla);
end

// definición de la tabla
reg [WACC-1:0] tabla [0:1023];

endmodule
