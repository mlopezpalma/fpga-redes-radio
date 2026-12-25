// Media exp media_exp_k #(W=16, G=8, KB=3):
module media_exp_k(
  input  clk,
  input  rst_n,
  output logic acc,
  output logic [1:0] y_val,
  output logic signed [W-1:0] y,
  input  x_val,
  input  signed [W-1:0] x,
  input  k
);

// Registros
logic signed [W+G+1:0] acc_reg;
logic signed [W+G-1:0] y_reg;
logic [1:0] v1_reg;

always_ff @(posedge clk or negedge rst_n) begin
  if (!rst_n) begin
    acc_reg <= 0;
    y_reg <= 0;
    v1_reg <= 2'b00;
  end else begin
    // Comportamiento en el flanco de subida del reloj
    if (x_val && !v1_reg[0]) begin
      // Nueva muestra, reinicia la acumuladora y el registro de la validez
      acc_reg <= 0;
      v1_reg <= 2'b01;
    end else if (!x_val && v1_reg[0]) begin
      // Fin de muestra, actualiza la media exponencial
      y_reg <= (acc_reg + ((x << G) - acc_reg) >> k);
      v1_reg <= 2'b10;
    end

    // Actualización de la acumuladora en cada muestra
    if (v1_reg[0]) begin
      acc_reg <= acc_reg + (((x << G) - acc_reg) >> k);
    end
  end
end

// Salidas
always_comb begin
  case (y_val)
    2'b00: begin
      acc = 1'b0;
      y = {W{1'b0}};
    end
    2'b01: begin
      acc = (acc_reg >> G)[W+G-1:W];
      y = y_reg;
    end
    2'b10: begin
      acc = 1'b0;
      y = {W{1'b0}};
    end
    default: begin
      acc = 1'b0;
      y = {W{1'b0}};
    end
  endcase
end

endmodule
