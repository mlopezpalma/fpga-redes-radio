module sd_lvds_r64(
  input clk,
  input rst,
  input [0:1] comp,
  output reg fb,
  output signed [11:0] y_val
);

// Parámetros
parameter R = 64;
parameter N = 2;
parameter WOUT = 12;

// Variables internas
reg [13:0] B; // bits internos
reg [31:0] escala; // escala

// Modelo de tensión (CIC de 29a)
module SD_modelo_tension(
  input clk,
  input rst,
  input signed [11:0] y,
  output reg tension_esperada
);
parameter R = 64;
parameter N = 2;

reg [31:0] calcular_escala;
always @(*) begin
  // La salida para el 100% de unos es R²/N^2 = 64²/2² = 1024
  calcular_escala = (R*R) / (N*N);
end

assign tension_esperada = {(y*calcular_escala)>>WOUT};
endmodule

// Modelo de salida (44b)
module SD_modelo_salida(
  input clk,
  input rst,
  input signed [11:0] y,
  output reg salida_bits
);
parameter R = 64;
parameter N = 2;
parameter WOUT = 12;

reg [31:0] calcular_escala;
always @(*) begin
  // La salida para el 100% de unos es R²/N^2 = 64²/2² = 1024
  calcular_escala = (R*R) / (N*N);
end

assign salida_bits = {(y*calcular_escala)>>WOUT};
endmodule

// Instancia del módulo sd_lvds
sd_lvds u_sd_lvds(
  .clk(clk),
  .rst(rst),
  .comp(comp),
  .fb(fb),
  .y(y)
);

// Instancia del modelo de tensión
SD_modelo_tension u_SD_modelo_tension(
  .clk(clk),
  .rst(rst),
  .y(y),
  .tension(tension_esperada)
);

// Calcula los bits internos B
reg [13:0] calcular_B;
always @(*) begin
  // B = 2 + 2·6 = 14 bits
  calcular_B = {1'b0, comp[0], comp[1], {6{1'b0}}};
end

assign B = calcular_B;

// Calcula la escala
reg [31:0] calcular_escala;
always @(*) begin
  // La salida para el 100% de unos es R²/N^2 = 64²/2² = 1024
  calcular_escala = (R*R) / (N*N);
end

assign escala = calcular_escala;

// Asigna y_val basado en B y escala
reg [11:0] calcular_y_val;
always @(*) begin
  // La salida se calcula como (y * escala) >> WOUT
  calcular_y_val = {(B*escala)>>WOUT};
end

assign y_val = calcular_y_val;

// Instancia del modelo de salida
SD_modelo_salida u_SD_modelo_salida(
  .clk(clk),
  .rst(rst),
  .y(y),
  .salida(salida_bits)
);

endmodule
