// Módulo que implementa el recuperador de reloj con interpolador lineal para el modelo del Gardner.
module gardner_lineal(
  input  wire clk,
  input  wire rst,
  input  wire [W-1:0] ent, // Entrada con signo de W bits
  output reg signed [W+3:0] sal, // Salida con signo de W+3 bits
  output reg signed [F-1:0] paso, // Fracción de símbolo por muestra
  output reg signed [32:0] err, // Detector de Gardner con signo de 32 bits
  output wire signed [W-1:0] sal_val, // Interpolante en el símbolo (sal_val)
  output reg signed [GP-1:0] e_out, // Salida del error (e)
  output reg signed [GI-1:0] se_out // Salida de la suma de errores (se)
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
  reg signed [GP-1:0] e_reg; // Registro del error (e)
  reg signed [GI-1:0] se_reg; // Registro de la suma de errores (se)

  // Lazo PI para el error
  always @(posedge clk or posedge rst) begin
    if (rst) begin
      e_reg <= 0;
      se_reg <= 0;
    end else begin
      e_reg <= GP ? {GP{e_reg[GP-1]}} : e_reg + e_reg[GP-1];
      se_reg <= GI ? {GI{se_reg[GI-1]}} : se_reg + se_reg[GI-1];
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
      err <= 0;
    end else begin
      err <= {32{err[31]}} + e_reg - se_reg; // Detector de Gardner con lazo PI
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

  // Salidas del error y suma de errores
  assign e_out = e_reg;
  assign se_out = se_reg;

  // Salida del interpolante en el símbolo (sal_val)
  assign sal_val = x_m + MU * (x_m1 - x_m);

endmodule
