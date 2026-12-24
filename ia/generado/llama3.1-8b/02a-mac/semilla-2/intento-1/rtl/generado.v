module mac (
  input clk,
  input rst,
  input [1:0] clr_en,
  input [A-1:0] a,
  input [B-1:0] b,
  output reg signed [WACC-1:0] acc,
  output wire val
);

  // Registros para a y b, producto y acumulador
  reg signed [A-1:0] a_reg;
  reg signed [B-1:0] b_reg;
  reg signed [2*WACC-1:0] p;
  reg signed [WACC-1:0] acc_reg;

  // Inicialización en reset
  always @(posedge rst) begin
    acc <= 0;
    val <= 0;
  end

  // Procesamiento de los datos
  always @(posedge clk) begin
    if (clr_en[1]) begin
      // Si clr está alto, carga el producto en el acumulador
      acc_reg <= p[WACC-1:0];
      val <= 0;
    end else if (clr_en[0]) begin
      // Si clr está bajo y en está alto, suma a*b al acumulador
      acc_reg <= envuelve(acc_reg + a_reg * b_reg, WACC);
      val <= 1;
    end else if (a_reg != a || b_reg != b) begin
      // Si a o b ha cambiado, actualiza los registros y el producto
      a_reg <= a;
      b_reg <= b;
      p <= {<<{p[2*WACC-1:0], 0}, a_reg * b_reg};
    end else begin
      // Si no se han cambiado a o b, solo actualiza el acumulador con el producto
      acc_reg <= envuelve(p[WACC-1:0], WACC);
      val <= int'(p[WACC] != 0);
    end

    // Actualización del valor de salida
    acc <= acc_reg;
  end

  // Definición de las constantes y tipos utilizados
  localparam A = 16;
  localparam B = 16;
  localparam WACC = 40;

endmodule
