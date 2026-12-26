module popcount_seg #(parameter N=64, W=$clog2(N)+1) (
  input clk,
  input [N-1:0] x,
  output reg [W-1:0] c
);

// Etapa 1: calcular cuatro popcount de N/4 bits y registrarlos
reg [7:0] p0, p1, p2, p3;

always @(posedge clk) begin
  // calcula los cuatro popcount de N/4 bits
  p0 = {x[3:0], x[N-1:4]};
  p1 = {x[7:4], x[15:8]};
  p2 = {x[31:16], x[39:32]};
  p3 = {x[47:40], x[N-1:48]};

  // registra los cuatro popcount
  p0_reg <= p0;
  p1_reg <= p1;
  p2_reg <= p2;
  p3_reg <= p3;
end

// Etapa 2: suma y registra la suma
reg [7:0] sum;

always @(posedge clk) begin
  // calcula las sumas de los cuatro popcount registrados en la etapa anterior
  sum = (p0_reg + p1_reg + p2_reg + p3_reg);
  c[6:4] <= {sum[7], sum[6], sum[5]};
  c[3:1] <= {sum[4], sum[3], sum[2]};
  c[0] <= sum[1];
end

// Registros para la etapa 1
reg [7:0] p0_reg, p1_reg, p2_reg, p3_reg;

initial begin
  // inicializa los registros con valores aleatorios
  $random seed (42); // esta es una semilla válida
  p0_reg <= $random(8);
  p1_reg <= $random(8);
  p2_reg <= $random(8);
  p3_reg <= $random(8);
end

endmodule
