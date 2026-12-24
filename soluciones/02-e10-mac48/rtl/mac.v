// Ejercicio 10 del capítulo 2: el MAC de 02a con 18 × 18 bits y 48 de acumulador.
// Está escrito para que la síntesis lo meta en un bloque DSP: registros
// de entrada, registro del producto y acumulador, como los del bloque.
module mac #(
  parameter WA   = 18,  // bits de a (con signo)
  parameter WB   = 18,  // bits de b (con signo)
  parameter WACC = 48   // bits del acumulador: WA + WB + bits de guarda
) (
  input  wire                   clk,
  input  wire                   rst,
  input  wire                   en,   // hay una pareja (a, b) válida
  input  wire                   clr,  // primera pareja de una suma nueva
  input  wire signed [WA-1:0]   a,
  input  wire signed [WB-1:0]   b,
  output reg  signed [WACC-1:0] acc,
  output reg                    val   // acc incluye una pareja nueva
);
  // etapa 1: registros de entrada (AREG y BREG del DSP)
  reg signed [WA-1:0] ar;
  reg signed [WB-1:0] br;
  reg                 en1, clr1;
  always @(posedge clk) begin
    ar <= a;  br <= b;
    en1  <= rst ? 1'b0 : en;
    clr1 <= clr;
  end

  // etapa 2: producto de WA + WB bits (MREG)
  reg signed [WA+WB-1:0] p;
  reg                    en2, clr2;
  always @(posedge clk) begin
    p    <= ar * br;
    en2  <= rst ? 1'b0 : en1;
    clr2 <= clr1;
  end

  // etapa 3: acumulador (PREG); clr carga el producto en vez de sumarlo
  always @(posedge clk) begin
    if (rst)
      acc <= 0;
    else if (en2)
      acc <= (clr2 ? 0 : acc) + p;
    val <= rst ? 1'b0 : en2;
  end
endmodule
