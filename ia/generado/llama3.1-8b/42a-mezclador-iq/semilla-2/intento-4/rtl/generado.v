module mezclador_iq #(
  parameter W = 12,
  parameter LATENCIA = 6
) (
  input logic clk,
  input logic rst,
  input signed [W-1:0] x,
  output signed [(W+1):0] i,
  output signed [(W+1):0] q
);

  // Oscilador local con parámetros ajustados
  reg signed [A-1:0] fcw;
  nco #( .N(32), .P(W), .A(A) ) osc (
    .clk(clk),
    .rst(rst),
    .fcw(fcw),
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
  reg signed [W+1:0] producto_iq, producto_q;

  always @(posedge clk) begin
    if (rst) begin
      producto_iq <= 0;
      producto_q <= 0;
    end else begin
      producto_iq <= ((x_reg[LATENCIA-1]*coseno + (1<<14)) >>> 15);
      producto_q <= (((1<<14) - (x_reg[LATENCIA-1]*sen)) >>> 15);
    end
  end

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

// Oscilador local con parámetros ajustados
module nco #( parameter N, parameter P, parameter A ) (
  input logic clk,
  input logic rst,
  output signed [A-1:0] fcw,
  output signed [P-1:0] coseno,
  output signed [P-1:0] sen
);
  reg signed [A-1:0] fcw_reg;
  reg signed [P-1:0] coseno_reg, sen_reg;

  always @(posedge clk) begin
    if (rst) begin
      fcw_reg <= 0;
      coseno_reg <= 0;
      sen_reg <= 0;
    end else begin
      fcw_reg <= fcw_reg + 1;
      coseno_reg <= coseno_reg + sin(fcw_reg);
      sen_reg <= sen_reg - sin(fcw_reg);
    end

  end
endmodule
