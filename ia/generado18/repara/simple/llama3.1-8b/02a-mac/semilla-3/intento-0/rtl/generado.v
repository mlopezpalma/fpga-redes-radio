module mac(
  input  wire       clk,
  input  wire [1:0] en_clr,
  input  wire [15:0] a, b,
  output reg [39:0] acc,
  output reg        val
);

  // Registro de acumulador con signo
  reg signed [39:0] producto;

  // Etapa 1: multiplicación
  always @(posedge clk)
    if (en_clr[0])
      producto = a * b;

  // Etapa 2: suma o carga del producto en el acumulador
  always @(posedge clk)
    if (~en_clr[0]) begin
      acc <= {40{1'b1}} + producto;
      val <= 1;
    end else if (en_clr[1])
      acc <= producto;

  // Etapa 3: envolver en complemento a dos
  always @(posedge clk)
    if (~en_clr[0]) begin
      acc <= {40{1'b1}} + acc - (1 << 40);
    end

endmodule
