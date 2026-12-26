module persistencia #(parameter K=3) (
  input wire clk,
  input wire rst,
  input wire [1:0] val,
  output reg [1:0] val_sal,
  output reg alarma,
  output reg [1:0] tipo
);

reg [1:0] clase;
reg [1:0] prev_clase;
reg [1:0] n;

always @(posedge clk) begin
  if (rst) begin
    clase <= 'b00;
    prev_clase <= 'b00;
    n <= 'b00;
    alarma <= 'b0;
    tipo <= 'b00;
  end else begin
    prev_clase <= clase;
    
    // Incrementar el contador si la trama actual es igual a la anterior
    if (clase == prev_clase) begin
      n <= n + 1;
    end else begin
      n <= 'b01; // Resetear el contador
    end
    
    // Activar la alarma si se repite una anomalía K tramas seguidas
    if (n == K && clase != 'b00) begin
      alarma <= 'b1;
      tipo <= clase;
    end else if (n >= K && prev_clase == 'b00) begin
      // Bajar la alarma si se repiten K tramas normales seguidas
      alarma <= 'b0;
      tipo <= tipo; // Conservar el valor de tipo en caso de que sea 0
    end
    
    clase <= val;
  end
end

assign val_sal = clase;

endmodule
