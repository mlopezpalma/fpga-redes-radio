module mac(
  input  wire       clk,
  input  wire [1:0] clr,
  input  wire       en,
  input  wire [15:0] a, b,
  output reg [39:0] acc,
  output reg        val,
  input  wire       rst
);

  // Registro de acumulador con signo
  reg signed [39:0] producto;

  // Etapa 1: multiplicación
  always @(posedge clk)
    if (en) begin
      producto <= a * b;
    end

  // Etapa 2: suma o carga del producto en el acumulador
  always @(posedge clk)
    if (~clr[0]) begin
      acc <= {40{1'b1}} + producto;
      val <= 1;
    end else if (clr[1])
      acc <= producto;

  // Etapa 3: envolver en complemento a dos
  always @(posedge clk)
    if (~clr[0]) begin
      acc <= {40{1'b1}} + acc - (1 << 40);
    end

  // Reseteo del acumulador y la validez
  always @(posedge rst) begin
    acc <= 0;
    val <= 0;
    en <= 0;
    clr[0] <= 0;
    clr[1] <= 0;
  end

endmodule
