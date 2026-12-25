// Módulo divisor secuencial con restauración
module divisor(
  input  wire clk,
  input  wire rst,
  input  wire inicio,
  input  [WX-1:0] x,
  input  [WN-1:0] n,
  output reg q[WX-1:0],
  output wire listo
);

  // Registros internos
  reg [WX-1:0] acumulado;
  reg [WX-1:0] cociente;

  // Estado del procesador
  reg inicio_x;   // True cuando estamos leyendo x
  reg inicio_n;   // True cuando estamos leyendo n

  // Comportamiento en función de los estados
  always @(posedge clk) begin
    if (rst) begin
      acumulado <= '0;
      cociente <= '0;
      inicio_x <= false;
      inicio_n <= false;
      listo <= false;
    end else if (inicio) begin
      // Lectura de x
      inicio_x <= true;
      inicio_n <= false;
    end else if (inicio_x && !neginicio_n) begin
      // Lectura de n
      acumulado <= x;
      inicio_x <= false;
      inicio_n <= true;
    end else if (!inicio_x && inicio_n) begin
      // Procesamiento del divisor
      if (acumulado[WX-1]) begin
        cociente[0] <= 1'b1;
        acumulado[WX-1:1] <= {1'b0, acumulado[WX-2]};
      end else begin
        cociente[0] <= 1'b0;
      end
      if (acumulado[WN-1]) begin
        // Resta de n a acumulado
        acumulado[WN-1:0] <= {acumulado[WN-2], acumulado[WN-1] - n};
      end else begin
        acumulado[WN-1:0] <= {acumulado[WN-2], acumulado[WN-1]};
      end
      inicio_n <= false;
    end else if (!inicio_x && !inicio_n) begin
      // Final de la operación
      cociente[WX-1:1] <= {cociente[WX-2], cociente[WX-1]};
      listo <= true;
    end
  end

endmodule

// Asignación continua fuera del bloque always
initial begin
  $display("Valor de n: %b", n);
  if (n == '0) begin
    q <= {(1 << WX)-1};
  end else begin
    // Espera a que listo sea verdadero
    @(posedge listo);
    q <= cociente;
  end
end
