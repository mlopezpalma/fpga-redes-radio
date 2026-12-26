// Módulo persistencia
module persistencia #(parameter K = 3) (
  input  wire clk,
  input  wire rst,
  input  wire [1:0] val,
  output reg [1:0] val_sal,
  output reg alarma,
  output reg [1:0] tipo
);

// Registros para la persistencia de tramas
reg [K-1:0] n;
reg [2:0] prev, clase;

initial begin
  n = 'd0;
  prev = 'd0;
  clase = val;
end

always @(posedge clk) begin
  if (rst == 1'b1) begin
    n <= 'd0;
    prev <= 'd0;
    clase <= val;
    alarma <= 1'b0;
    tipo <= 2'd2; // valor inicial para tipo
  end else begin
    // Incrementar o reiniciar el contador de tramas seguidas
    if (val != prev) begin
      n <= 1'd1;
      prev <= val;
    end else begin
      n <= n + 1'd1;
    end

    // Alarma si se alcanza la ventana de K tramas seguidas con una anomalía
    if (n == K && val != 'd0) begin
      alarma <= 1'b1;
      tipo <= val; // asignar el valor de val a tipo
    end else if (n == K && val == 'd0) begin
      alarma <= 1'b0;
      // Conservar el tipo de anomalía anterior
      tipo <= prev[2:1]; // leer los dos bits menos significativos de prev
    end else begin
      alarma <= 1'b0;
    end

    // Limitar valores de tipo a 0 o 1
    if (tipo > 1'd1) tipo <= 1'd1;

    // Salida registrada del valor actual
    val_sal <= clase;
  end
end

endmodule
