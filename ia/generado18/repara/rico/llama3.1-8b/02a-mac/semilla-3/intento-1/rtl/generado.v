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
    if (en_clr[1]) begin
      acc <= producto;
      val <= 1;
    end else begin
      if (en_clr[0])
        acc <= {40{1'b1}} + acc - (1 << 40);
      else
        acc <= {40{1'b1}} + producto;
    end

endmodule
