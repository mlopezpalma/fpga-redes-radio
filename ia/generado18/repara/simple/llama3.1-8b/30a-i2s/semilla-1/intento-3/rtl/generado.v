// Módulo que implementa el maestro I2S.
module i2s #(parameter W = 24, parameter DIV = 4)(
  input clk,
  input rst,

  // Entradas:
  input [W-1:0] izq,      // Muestra de W bits en la ranura izquierda (MSB primero).
  input [W-1:0] der,      // Muestra de W bits en la ranura derecha (MSB primero).

  // Salidas:
  output reg [W-1:0] sd_out,  // Bit que sale en cada periodo de bclk.
  output reg lrck,           // Cambio de ranura izquierda a derecha o viceversa.
  output reg pide,           // Pide la trama actual (un ciclo).
  output reg val_rx,         // Valor recibido es válido (un ciclo).

  // Entradas y salidas del receptor:
  input [W-1:0] sd_in,
  output reg [W-1:0] izq_rx,  // Muestra de W bits en la ranura izquierda.
  output reg [W-1:0] der_rx   // Muestra de W bits en la ranura derecha.

);

  // Registros para la trama actual:
  reg [PERIODOS*2-1:0] t;
  reg [PERIODOS-1:0] idx;      // Índice dentro de la trama actual.
  reg [W-1:0] izq_act, der_act; // Muestras actuales.

  // Registros para el receptor:
  reg [W-1:0] sd_in_reg;

  // Comportamiento sincronizado con clk:
  always @(posedge clk) begin
    if (rst)
      idx <= 'd0;
    else
      idx <= idx + 1;

    lrck <= ~lrck;         // Cambio de ranura cada PERIODOS ciclos.
    sd_out <= t[idx];      // El bit que sale en cada periodo es el siguiente del MSB.

    // Pide la trama actual cuando sea necesario (un ciclo).
    if (idx == 0)
      pide <= 'd1;
    else
      pide <= 'd0;

    // Valido cuando se recibe una muestra válida (un ciclo).
    if (sd_in_reg != t[idx])
      val_rx <= 'd1;
    else
      val_rx <= 'd0;

    // Actualizo el receptor con la muestra actual.
    izq_rx <= izq_act;
    der_rx <= der_act;
  end

  // Comportamiento sincronizado con bclk:
  always @(posedge clk) begin
    if (rst)
      sd_in_reg <= 'd0;
    else
      sd_in_reg <= sd_in;

    // Actualizo la muestra actual cuando cambia lrck o llega un nuevo bit de sd_in.
    if ((lrck == 'd1 && idx % PERIODOS == 31) || (idx < PERIODOS && sd_in_reg != t[idx]))
      begin
        izq_act <= t[idx];
        der_act <= t[idx + PERIODOS];
      end

    // Sincronizo bclk con clk:
    if (rst)
      $display("Reset");
    else
      $display("%0d", idx);
  end

  // Inicializaciones:
  initial
    begin
      sd_out <= 'd0;
      lrck <= 'd0;
      pide <= 'd0;
      val_rx <= 'd0;

      izq_rx <= 'd0;
      der_rx <= 'd0;

      idx <= 'd0;
      t <= 'd0;
    end

  // Definición de los parámetros:
  localparam PERIODOS = (DIV * W) / 32;  // Cálculo del número de periodos por trama.

  // Agrego la salida bclk:
  output reg [1:0] bclk;

  always @(posedge clk) begin
    if (rst)
      bclk <= 'd0;
    else
      bclk <= idx % DIV == 0 ? 'd1 : 'd0;
  end

endmodule
