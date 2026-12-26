module pwm #(parameter W=8) (
  input clk,
  input rst,
  input signed [W-1:0] x_in,
  output reg y
);

reg [W-1:0] count;
reg [W-1:0] cycle;

always @(posedge clk)
begin
  if (rst)
    count <= 'b0;
  else
    count <= count + 1'b1;
end

always @(posedge clk)
begin
  if (count == 'b0)
    cycle <= x_in + 2**(W-1);
  end

always @(posedge clk)
begin
  y <= 1'b1;
  if ((count < cycle) && (rst == 'b0))
    y <= 1'b0;
end

// Comparación con el modelo
parameter WIDTH = 32;

reg [WIDTH-1:0] x_model;
reg [WIDTH-1:0] y_model;
reg [WIDTH-1:0] count_model;
reg [WIDTH-1:0] cycle_model;

initial begin
  $readmemh("modelo.txt", x_model);
  $readmemh("y_modelo.txt", y_model);

  // Inicialización del modelo
  count_model <= 'b0;
  cycle_model <= x_model + 2**(W-1);

  // Simulación
  wire signed [W-1:0] x_out; // Declaramos una variable de tipo wire para almacenar la salida del módulo

  integer i;
  for (i = 0; i < WIDTH; i++)
    begin
      @(posedge clk);
      count_model <= count_model + 1'b1;
      if (count_model == 'b0)
        cycle_model <= x_model + 2**(W-1);

      // Comprobación de la salida
      $display("Count: %d, Cycle: %d, Y: %d", count_model, cycle_model, y);
      assert(y == y_model[i]);
    end
end

// Prueba aleatoria con semilla fija
reg [WIDTH-1:0] seed;

initial begin
  seed <= 'h12345678;
  $display("Semilla: %h", seed);

  // Generación de una secuencia aleatoria
  wire signed [W-1:0] x_out2; // Declaramos otra variable de tipo wire para almacenar la salida del módulo

  integer j;
  for (j = 0; j < WIDTH; j++)
    begin
      @(posedge clk);
      x_out2 <= {seed[j], seed[j+1]}; // Actualizamos la variable de tipo wire con la salida del módulo
      count_model <= 'b0;
      cycle_model <= x_out2 + 2**(W-1);

      // Comprobación de la salida
      $display("Count: %d, Cycle: %d, Y: %d", count_model, cycle_model, y);
      assert((y == 1'b1) && (count < cycle));
    end
end

endmodule
