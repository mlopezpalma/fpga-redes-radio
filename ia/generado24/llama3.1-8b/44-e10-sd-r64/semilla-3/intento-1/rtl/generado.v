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

// Instancia del módulo sd_lvds
sd_lvds u_sd_lvds(
  .clk(clk),
  .rst(rst),
  .comp(comp),
  .fb(fb),
  .y(y)
);

// Instancia del modelo de tensión (CIC de 29a)
SD_modelo_tension SD_modelo_tension(
  .clk(clk),
  .rst(rst),
  .y(y),
  .tension(tension_esperada)
);

// Calcula los bits internos B
assign B = {1'b0, comp[0], comp[1], {6{1'b0}}};

// Calcula la escala
reg [31:0] calcular_escala;
always @(*) begin
  // La salida para el 100% de unos es R²/N^2 = 64²/2² = 1024
  calcular_escala = (R*R) / (N*N);
end

// Asigna la escala a la variable interna
assign escala = calcular_escala;

// Calcula y_val basado en B y escala
reg [11:0] calcular_y_val;
always @(*) begin
  // La salida se calcula como (y * escala) >> WOUT
  calcular_y_val = {(B*escala)>>WOUT};
end

// Asigna y_val a la salida del módulo
assign y_val = calcular_y_val;

// Instancia del modelo de salida (44b)
SD_modelo_salida SD_modelo_salida(
  .clk(clk),
  .rst(rst),
  .y(y),
  .R(R),
  .N(N),
  .WOUT(WOUT),
  .salida(salida_bits)
);

// Asigna la salida del modelo de salida a y_val
assign y_val = salida_bits;

endmodule
