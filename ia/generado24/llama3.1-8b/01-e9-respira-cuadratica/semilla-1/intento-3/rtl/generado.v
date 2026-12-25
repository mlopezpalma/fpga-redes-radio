// Módulo de contador libre de N bits
module contador_libre(
  input clk,
  input rst,
  output reg [N-1:0] cuenta
);

  always @(posedge clk)
    if (rst) cuenta <= 'b0;
    else cuenta <= cuenta + 1;

endmodule

// Módulo de respira_cuadratica
module respira_cuadratica(
  input clk,
  input rst,
  output reg led_respira
);

  parameter N = 25; // número de bits del contador
  parameter W = 8; // ancho del brillo

  wire [N-1:0] cuenta;
  wire [W-1:0] b;

  assign b = (cuenta[N-1:N-W] ^ ~cuenta[N-1]) & {(1 << W) - 1};
  assign brillo = (b * b);

  contador_libre cnt(
    .clk(clk),
    .rst(rst),
    .cuenta(cuenta)
  );

  always @(posedge clk)
    if (!rst) led_respira <= ((cuenta[W-1:0] < brillo[N-W-1:N-1]) && (cuenta[N-1]));

endmodule
