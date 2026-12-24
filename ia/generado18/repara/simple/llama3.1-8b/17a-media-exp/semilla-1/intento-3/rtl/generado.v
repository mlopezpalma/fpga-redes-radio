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
  reg signed [(W + G):0] acc;
  reg v1;

  parameter W = 16;   // bits de x (y de acc)
  parameter K = 4;    // desplazamiento en la suma
  parameter G = 4;    // número de bits de guarda

  // Redondeo al más cercano.
  logic signed [(W + G):0] y_next;

  always_ff @(posedge clk) begin
    if (rst) begin
      acc <= 'd0;
      v1 <= 'd0;
      y_val <= 'd0;
    end else begin
      // Redondeo al más cercano.
      y_next = (acc + (1 << (G - 1))) >> G;

      // Actualización de acc en cada flanco con x_val = 1.
      if (x_val) begin
        acc <= acc + (((x << G) - acc) >> K);
      end

      // Redondeo al más cercano.
      y <= y_next;
      v1 <= x_val;

      // Registros de salida: con el acc de antes del flanco.
      if (rst) begin
        acc <= 'd0;
      end else begin
        acc <= acc_next;
      end

      // Actualización de acc en cada flanco con x_val = 1.
      if (x_val) begin
        acc_next <= acc + (((x << G) - acc) >> K);
      end
    end
  end

  // Latencia de 2 flancos.
  always_comb begin
    if (rst) begin
      y_val = 'd0;
    end else begin
      y_val = v1;
    end
  end

endmodule
