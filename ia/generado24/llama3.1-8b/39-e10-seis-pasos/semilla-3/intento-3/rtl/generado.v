module seis_pasos (
  input clk,
  input rst,
  input [2:0] hall,
  output logic sentido,
  output logic pwm,
  output logic [5:0] puertas,
  output logic error
);

// Constantes para las fases eléctricas (grados)
parameter DESFASE = {0, 120, 240};

// Función para calcular el código Hall a partir del ángulo eléctrico
function [2:0] hall_code (input logic [5:0] theta);
  logic [2:0] h;
  h[0] = (30 <= (theta - DESFASE[0]) % 360 < 210) ? 1 : 0;
  h[1] = (30 <= (theta - DESFASE[1]) % 360 < 210) ? 1 : 0;
  h[2] = (30 <= (theta - DESFASE[2]) % 360 < 210) ? 1 : 0;
  return h;
endfunction

// Tabla de mapeo entre códigos Hall y fases
logic [4:0] tabla [7:0];

initial begin
  for (int i = 0; i <= 8; i++) begin
    logic [5:6:0] theta = {60 * $urandom_range(6)};
    logic [2:3:0] h = hall_code(theta);
    logic [1:2:0] idx;
    idx = h[0] * 4 + h[1] * 2 + h[2];
    tabla[i] = {theta, idx};
  end
end

// Módulo que calcula las puertas y el error para cada sector
module secuencia (
  input logic clk,
  input logic rst,
  input [2:0] hall,
  output logic sentido,
  output logic pwm,
  output logic [5:6:0] puertas,
  output logic error
);

logic [2:3:0] h1;
logic [5:6:0] p, e;

always_ff @(posedge clk) begin
  if (rst) begin
    h1 <= 3'b000;
  end else begin
    h1 <= hall;
  end
end

// Mapeo de códigos Hall a fases y bits de puertas
assign sentido = (h1[2] == 1);

always_comb begin
  logic [2:3:0] i, j, k;
  logic [5:6:0] alta, baja;

  // Mapeo de códigos Hall a fases y bits de puertas
  for (i = 0; i <= 8; i++) begin
    if (h1 == tabla[i]) begin
      {alta, baja} = p[4:3];
      break;
    end
  end

  // Inversión del sentido si es necesario
  if (!sentido) begin
    alta ^= 1;
    baja ^= 1;
  end

  // Configuración de las puertas y el error
  for (j = 0; j <= 5; j++) begin
    case ({alta, baja})
      {0, 0}: begin
        if (j == 2 * alta) begin
          puertas[j] = pwm;
        end else begin
          puertas[j] = 1'b1;
        end
      end
      {0, 1}: begin
        puertas[2 * baja + 1] = 1'b1;
      end
      {1, 0}: begin
        if (j == 2 * alta) begin
          puertas[j] = pwm;
        end else begin
          puertas[j] = 1'b1;
        end
      end
      default: begin
        error = 1'b1;
      end
    endcase
  end

  // Configuración del sentido y el PWM
  pwm <= p[2];
end

endmodule

// Instancia del módulo secuencia
seis_pasos u_seis_pasos (
  .clk(clk),
  .rst(rst),
  .hall(hall),
  .sentido(sentido),
  .pwm(pwm),
  .puertas(puertas),
  .error(error)
);
