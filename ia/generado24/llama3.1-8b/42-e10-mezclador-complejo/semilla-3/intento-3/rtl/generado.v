module mezclador_complejo #(
  parameter W = 12 // Ancho del signo
) (
  input clk, rst, // Síncrono, alto
  input [W-1:0] fcw, // Frecuencia de salida (una muestra por ciclo)
  input signed[W-1:0] xi, xq, // Entradas complejas con signo (una muestra por ciclo)
  output signed[W+1:0] yi, yq // Salidas complejas con signo
);

  // Módulo NCO de hdl/43a-nco
  wire [W-1:0] s, c; // Fase y coseno del NCO

  // Redondeo y latencia (42a)
  reg signed[W+1:0] yi_r, yq_r;

  localparam R = W + 1; // Definir el ancho del redondeo como W+1

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      yi_r <= 'b0;
      yq_r <= 'b0;
    end else begin
      // Calculo de la mezcla compleja
      yi_r <= xi * c - xq * s + 1 << ((W+1)-R);
      yq_r <= xq * c + xi * s - 1 << ((W+1)-R);
    end
  end

  assign yi = yi_r[W+:W];
  assign yq = yq_r[W+:W];

endmodule
