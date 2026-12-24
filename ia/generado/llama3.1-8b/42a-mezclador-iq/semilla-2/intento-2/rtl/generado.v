module mezclador_iq #(
  parameter W = 12,
  parameter LATENCIA = 6,
  parameter A = 16, // Parámetro del módulo nco
  parameter N = 32, // Parámetro del módulo nco
  parameter P = W, // Parámetro del módulo nco
  parameter FCW = 0x1000_0000, // Frecuencia de muestreo (opcional)
  parameter LATENCIA_NCO = 4 // Latencia del NCO (opcional)
) (
  input logic clk,
  input logic rst,
  input signed [W-1:0] x,
  output signed [(W+1):0] i,
  output signed [(W+1):0] q
);
  // Oscilador local con parámetros ajustados
  nco #( .N(N), .P(P), .A(A) ) osc (
    .clk(clk),
    .rst(rst),
    .fcw(FCW),
    .coseno(coseno),
    .sen(sen)
  );

  // Retardo de x
  reg [LATENCIA-1:0] x_reg;
  assign x_reg[0] = x;
  always @(posedge clk) begin
    if (rst) begin
      for (int i=0; i<LATENCIA; i++) begin
        x_reg[i] <= 0;
      end
    end else begin
      for (int i=LATENCIA-1; i>0; i--) begin
        x_reg[i] <= x_reg[i-1];
      end
      x_reg[0] <= x;
    end
  end

  // Multiplicación de x por el oscilador local
  assign producto_iq = (x_reg[LATENCIA-1]*coseno + (1<<14)) >>> 15;
  assign producto_q = ((1<<14) - (x_reg[LATENCIA-1]*sen)) >>> 15;

  // Redondeo de los productos
  reg [(W+1):0] i_reg, q_reg;
  always @(posedge clk) begin
    if (rst) begin
      i_reg <= 0;
      q_reg <= 0;
    end else begin
      i_reg <= producto_iq;
      q_reg <= producto_q;
    end
  end

  // Salidas
  assign i = i_reg;
  assign q = q_reg;
endmodule
