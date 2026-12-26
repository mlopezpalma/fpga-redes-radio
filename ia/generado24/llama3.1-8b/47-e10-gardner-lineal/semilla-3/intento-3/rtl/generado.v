// gardner_lineal.v
module gardner_lineal (
  input clk,
  input rst,
  input [W-1:0] ent, // señal de entrada con signo (una muestra por ciclo)
  output reg signed [W+3:0] sal, // salida con signo y longitud W+3
  output reg signed [F-1:0] paso, // fracción de símbolo por muestra
  output reg signed [32:0] err, // detector de Gardner (errores)
  output reg signed [GP:0] sal_val // valor del interpolante en el símbolo
);

parameter W = 12;
parameter F = 16;
parameter MU = 12;
parameter GP = 11;
parameter GI = 18;

reg signed [W-1:0] x_m; // muestra actual de la señal de entrada
reg signed [W-1:0] x_m_1; // muestra anterior de la señal de entrada

reg signed [(F-1)*2-1:0] s; // suma de errores
reg signed [(GI-1)*2-1:0] e; // error acumulado (Lazo PI)

wire signed [W+3:0] y_m; // interpolante lineal en x_m

always @(posedge clk or posedge rst) begin
  if (rst) begin
    s <= 'd0;
    e <= 'd0;
  end else begin
    s <= s + ent;
    e <= e + ((ent - x_m) * MU);
  end
end

// Calculo del interpolante lineal en x_m
always @(posedge clk or posedge rst)
begin
  if (rst) begin
    y_m <= 'd0;
  end else begin
    y_m <= x_m + ((x_m_1 - x_m) * MU);
  end
end

assign sal = {y_m[W-1:0], {2{y_m[W]}}}; // salida con interpolante lineal

// Corregido: paso es el bit más bajo de s, no una parte del registro
assign paso = s[(F-1)*2-2]; // fracción de símbolo por muestra

assign err = e[GI-1:0]; // detector de Gardner (errores)
assign sal_val = x_m + ((x_m_1 - x_m) * MU); // valor del interpolante en el símbolo

endmodule
