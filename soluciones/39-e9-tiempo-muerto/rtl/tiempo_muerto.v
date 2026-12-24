// Tiempo muerto de una rama del puente: tras cada cambio de pwm, D ciclos
// con los dos transistores abiertos; después conduce el que toca.
module tiempo_muerto #(
  parameter D  = 50,   // ciclos de tiempo muerto (500 ns a 100 MHz)
  parameter CW = 6     // bits del contador: 2^CW > D
) (
  input  wire clk,
  input  wire rst,
  input  wire pwm,     // salida de 39b-svpwm para esta rama
  output wire alto,    // puerta del transistor de arriba
  output wire bajo     // puerta del transistor de abajo
);
  reg          p;      // pwm registrado
  reg [CW-1:0] n;      // ciclos desde el último cambio, hasta D
  always @(posedge clk) begin
    if (rst) begin
      p <= 1'b0;
      n <= 0;
    end else begin
      p <= pwm;
      if (pwm != p)  n <= 0;
      else if (n != D) n <= n + 1'b1;
    end
  end
  assign alto =  p & (n == D);
  assign bajo = ~p & (n == D);
endmodule
