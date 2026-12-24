module mac(
  input  wire       clk,
  input  wire [1:0] clr_en, // Cambiado a clr_en para reflejar la señal combinada
  input  wire [15:0] a, b,
  output reg [39:0] acc,
  output reg        val
);

  // Registro de acumulador con signo
  reg signed [39:0] producto;

  // Etapa 1: multiplicación
  always @(posedge clk)
    if (clr_en[0]) begin
      producto = a * b;
      acc <= producto;
      val <= 1;
    end

  // Etapa 2: suma o carga del producto en el acumulador
  always @(posedge clk)
    if (~clr_en[0]) begin
      acc <= {40{1'b1}} + producto - (1 << 40);
      val <= 1;
    end

endmodule
