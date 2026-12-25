// Módulo que implementa el recuperador de reloj con interpolador lineal para el modelo del Gardner.
module gardner_lineal(
  input  wire clk,
  input  wire rst,
  input  wire [W-1:0] ent, // Entrada con signo de W bits
  output reg signed [W+3:0] sal, // Salida con signo de W+3 bits
  output reg signed [F-1:0] paso, // Fracción de símbolo por muestra
  output reg signed [32:0] err // Detector de Gardner con signo de 32 bits
);

  // Parámetros del módulo
  localparam W = 12;
  localparam F = 16;
  localparam MU = 12; // Factor de interpolación (mu)
  localparam GP = 11; // Tamaño del buffer de error (GP)
  localparam GI = 18; // Tamaño del buffer de suma de errores (GI)

  // Registros y señales internas
  reg signed [W+3:0] x_m, x_m1; // Muestras actuales y anteriores
  reg signed [F-1:0] paso_ant; // Fracción de símbolo por muestra anterior
  wire signed [GP-1:0] e; // Error actual (e)
  wire signed [GI-1:0] se; // Suma de errores actual (se)
  reg signed [32:0] err_ant; // Detector de Gardner anterior

  // Lazo PI para el error
  always @(posedge clk or posedge rst) begin
    if (rst) begin
      e <= 0;
      se <= 0;
    end else begin
      e <= GP ? {GP{e[GP-1]}} : e + e[GP-1];
      se <= GI ? {GI{se[GI-1]}} : se + se[GI-1];
    end
  end

  // Interpolador lineal para obtener la muestra actual (x_m)
  always @(posedge clk or posedge rst) begin
    if (rst) begin
      x_m <= 0;
      x_m1 <= 0;
    end else begin
      x_m <= ent;
      x_m1 <= {MU{ent[MU-1]}}; // Interpolación lineal con mu = MU
    end
  end

  // Calculo de la fracción de símbolo por muestra (paso)
  always @(posedge clk or posedge rst) begin
    if (rst) begin
      paso <= 0;
    end else begin
      paso <= F ? {F{paso[F-1]}} : paso + paso[F-1];
    end
  end

  // Calculo del detector de Gardner (err)
  always @(posedge clk or posedge rst) begin
    if (rst) begin
      err_ant <= 0;
    end else begin
      err_ant <= {32{err_ant[31]}} + e - se; // Detector de Gardner con lazo PI
      err <= err_ant; // Salida del detector de Gardner
    end
  end

  // Calculo de la salida (sal)
  always @(posedge clk or posedge rst) begin
    if (rst) begin
      sal <= 0;
    end else begin
      sal <= x_m + MU * (x_m1 - x_m); // Interpolador lineal con mu = MU
    end
  end

endmodule
