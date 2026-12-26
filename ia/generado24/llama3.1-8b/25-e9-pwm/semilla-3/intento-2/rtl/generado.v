module pwm #(parameter W=8)
  (
    input clk,
    input rst,
    input signed [W-1:0] x,
    output reg y
  );

  // Contador de W bits
  reg [W-1:0] count;

  always @(posedge clk) begin
    if (rst) begin
      count <= 'b0;
      y <= 'b0;
    end else begin
      count <= (count + 1);
      if (count == 2**W - 1) begin
        // Cálculo del ciclo de trabajo
        count <= 'b0;
        y <= x[0] ? 1 : 0;
      end
    end
  end

endmodule

module pwm_testbench #(parameter W=8)
  (
    input clk,
    input rst,
    output reg pass
  );

  // Modelo del PWM
  reg [W-1:0] x;

  // Instancia del módulo PWM
  pwm #(.W(W)) u_pwm (
    .clk(clk),
    .rst(rst),
    .x(x),
    .y(y)
  );

  // Puerto de salida para la prueba aleatoria
  wire [W-1:0] y_modelo;

  reg test_pass = 1'b1;
  initial begin
    clk <= 'b0;
    rst <= 'b1;
    pass <= 'b0;
    x <= $random;
    y_modelo <= pwm(x, W);
    @(posedge clk);
    rst <= 'b0;
    // Prueba aleatoria con semilla fija
    for (int i = 0; i < 10000; i++) begin
      x <= $random;
      @(posedge clk);
      if (y !== y_modelo) begin
        test_pass <= 1'b0;
        break;
      end
    end
    // Comprobación de densidad media de unos
    for (int i = 0; i < 10000; i++) begin
      x <= $random;
      @(posedge clk);
      if (($countones(y) !== $countones(x)) || ($countones(~y) !== $countones(~x))) begin
        test_pass <= 1'b0;
        break;
      end
    end
    // Verificar si la prueba pasó correctamente
    pass <= test_pass;
  end

endmodule
