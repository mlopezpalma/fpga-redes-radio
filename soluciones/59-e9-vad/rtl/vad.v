// Detector de actividad de voz (ejercicio 53.9) sobre la salida de 59a:
// S = suma de las 16 energías de la trama; voz si S > UMBRAL, y H tramas
// más de «colgado» tras la última activa.
module vad #(
  parameter UMBRAL = 550,             // en octavos de octava, sumados
  parameter H      = 4                // tramas de colgado
) (
  input  wire        clk,
  input  wire        rst,
  input  wire        val,             // una banda de 59a
  input  wire [3:0]  b,
  input  wire [7:0]  l,
  output reg         val_sal,         // un ciclo por trama
  output reg         voz,
  output reg  [11:0] s                // suma de la trama
);
  reg [11:0] acc;
  reg [3:0]  cnt;
  wire [11:0] suma = ((b == 4'd0) ? 12'd0 : acc) + l;
  wire        act  = (suma > UMBRAL);
  always @(posedge clk) begin
    val_sal <= 1'b0;
    if (rst) begin
      acc <= 0;  cnt <= 0;  voz <= 1'b0;
    end else if (val) begin
      acc <= suma;
      if (b == 4'd15) begin           // trama completa
        s <= suma;
        voz <= act || (cnt != 0);
        cnt <= act ? H : (cnt != 0) ? cnt - 1'b1 : 4'd0;
        val_sal <= 1'b1;
      end
    end
  end
endmodule
