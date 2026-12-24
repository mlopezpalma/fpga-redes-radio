// Media exponencial con signo, en enteros W bits con signo.
module media_exp(
  input logic clk,
  input logic rst,
  input logic signed [W-1:0] x,
  input logic x_val,

  output logic signed [W+G-1:0] y,
  output logic y_val
);

  // Latencia de 2 flancos.
  logic signed [W+G-1:0] acc, acc_next;
  logic v1, v1_next;

  parameter W = 16;   // bits de x (y de acc)
  parameter K = 4;    // desplazamiento en la suma
  parameter G = 4;    // número de bits de guarda

  always_ff @(posedge clk) begin
    if (rst) begin
      acc <= 'd0;
      v1 <= 'd0;
      y_val <= 'd0;
      y <= 'd0;
    end else begin
      // Redondeo al más cercano.
      logic signed [W+G-1:0] y_next = (acc + (1 << (G - 1))) >> G;

      // Actualización de acc en cada flanco con x_val = 1.
      if (x_val) begin
        acc <= acc + (((x << G) - acc) >> K);
      end

      // Registros de salida: con el acc de antes del flanco.
      y <= y_next;
      v1_next <= x_val;

      // Latencia de 2 flancos.
      if (v1 == v1_next) begin
        y_val <= v1;
      end else begin
        y_val <= 'd0;
      end
    end
  end

endmodule
