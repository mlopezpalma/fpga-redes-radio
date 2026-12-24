// Alarma con persistencia (ejercicio 53.10) sobre la clase de 59d: la alarma
// sube cuando una anomalía se repite K tramas seguidas y baja tras K normales.
module persistencia #(
  parameter K = 3
) (
  input  wire       clk,
  input  wire       rst,
  input  wire       val,              // una trama clasificada
  input  wire [1:0] clase,
  output reg        val_sal,
  output reg        alarma,
  output reg  [1:0] tipo              // anomalía de la alarma
);
  reg [1:0] prev;
  reg [3:0] n;                        // tramas seguidas de la misma clase
  wire [3:0] nn = (clase == prev) ? ((n == K) ? n : n + 1'b1) : 4'd1;
  always @(posedge clk) begin
    val_sal <= val && !rst;
    if (rst) begin
      prev <= 0;  n <= 0;  alarma <= 1'b0;  tipo <= 0;
    end else if (val) begin
      prev <= clase;
      n    <= nn;
      if (nn == K) begin
        alarma <= (clase != 2'd0);
        if (clase != 2'd0) tipo <= clase;
      end
    end
  end
endmodule
