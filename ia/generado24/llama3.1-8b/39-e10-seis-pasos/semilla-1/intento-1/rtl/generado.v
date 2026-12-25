// Módulo para la conmutación trapezoidal de un BLDC con tres sensores Hall
module seis_pasos(
    input clk,
    input rst,
    input [2:0] hall, // {Ha, Hb, Hc}
    output reg sentido, // 0: par positivo; 1: par negativo
    output reg pwm, // trocea el transistor de arriba que conduce
    output reg [5:0] puertas, // {ah, al, bh, bl, ch, cl} registradas y error
    output reg error
);

// Constantes para la tabla de fem trapezoidal
parameter DESFASE = 3'd0; // fases a, b, c (grados eléctricos)
parameter NUM_SECTORES = 6;

// Variables para almacenar el código Hall y las señales de salida
reg [2:0] codigo_hall;
reg [1:0] sentido_reg;
reg pwm_reg;
reg [5:0] puertas_reg;
reg error_reg;

// Función para calcular la tabla de fem trapezoidal
function [1:0] tabla_fem (input [2:0] hall);
    parameter DESFASE = 3'd0; // fases a, b, c (grados eléctricos)
    parameter NUM_SECTORES = 6;
    reg [NUM_SECTORES-1:0][5:0] tabla;
    integer i, j;

    for (i = 0; i < NUM_SECTORES; i++) begin
        tabla[i][4] = $signed($fmod((60 + 60 * i), 360)) - DESFASE[2];
        tabla[i][3] = $signed($fmod((120 + 60 * i), 360)) - DESFASE[1];
        tabla[i][2] = $signed($fmod((180 + 60 * i), 360)) - DESFASE[0];
    end

    for (i = 0; i < NUM_SECTORES; i++) begin
        integer max_idx, min_idx;
        reg [3:0] hall_tmp;

        // Obtener el código Hall actualizado
        hall_tmp = {hall[2], hall[1], hall[0]};
        if (i == 0) begin
            max_idx = tabla[i][4];
            min_idx = tabla[i][2];
        end else begin
            for (j = 3; j < NUM_SECTORES * 6 - 1; j++) begin
                if ((tabla[i-1][j] > tabla[i-1][max_idx]) || 
                    (tabla[i-1][j] == tabla[i-1][max_idx] && 
                     tabla[i-1][j+1] > tabla[i-1][min_idx])) begin
                    max_idx = j;
                end else if ((tabla[i-1][j] < tabla[i-1][min_idx]) || 
                            (tabla[i-1][j] == tabla[i-1][min_idx] && 
                             tabla[i-1][j+1] < tabla[i-1][max_idx])) begin
                    min_idx = j;
                end
            end
        end

        // Actualizar el código Hall y las señales de salida
        codigo_hall = hall_tmp;
        sentido_reg = 0; // par positivo por defecto
        if (i == 1 || i == 3) begin
            sentido_reg = 1; // par negativo en sectores 1 y 3
        end

        tabla_fem = {max_idx[2], max_idx[1], min_idx[2], min_idx[1]};
    end
endfunction

// Proceso principal del módulo
always @(posedge clk) begin
    if (rst) begin
        sentido <= 0;
        pwm <= 0;
        puertas <= 'b000000;
        error <= 0;
    end else begin
        // Calcular el código Hall actualizado y las señales de salida
        codigo_hall <= hall;

        case (codigo_hall)
            3'b001: sentido_reg = 1; pwm_reg = 1; puertas_reg[5] = 1; puertas_reg[4] = 0;
            3'b010: sentido_reg = 0; pwm_reg = 1; puertas_reg[5] = 0; puertas_reg[4] = 1;
            3'b011: sentido_reg = 0; pwm_reg = 1; puertas_reg[5] = 0; puertas_reg[4] = 1;
            3'b100: sentido_reg = 0; pwm_reg = 1; puertas_reg[5] = 0; puertas_reg[4] = 1;
            default: error_reg = 1;
        endcase

        // Actualizar las señales de salida
        sentido <= sentido_reg;
        pwm <= pwm_reg;
        puertas <= puertas_reg;

        // Verificar si hay un error en el código Hall
        if (error_reg) begin
            error <= 1;
        end else begin
            error <= 0;
        end
    end
end

// Módulo para la secuencia de entradas
module secuencia(
    input [2:0] hall,
    output reg sentido,
    output reg pwm,
    output reg [5:0] puertas,
    output reg error
);

    parameter NUM_SECTORES = 6;

    // Variables para almacenar el código Hall y las señales de salida
    reg [2:0] codigo_hall_reg;
    reg [1:0] sentido_reg;
    reg pwm_reg;
    reg [5:0] puertas_reg;
    reg error_reg;

    always @(posedge clk) begin
        // Calcular el código Hall actualizado y las señales de salida
        codigo_hall_reg <= hall;

        case (codigo_hall_reg)
            3'b001: sentido_reg = 1; pwm_reg = 1; puertas_reg[5] = 1; puertas_reg[4] = 0;
            3'b010: sentido_reg = 0; pwm_reg = 1; puertas_reg[5] = 0; puertas_reg[4] = 1;
            3'b011: sentido_reg = 0; pwm_reg = 1; puertas_reg[5] = 0; puertas_reg[4] = 1;
            3'b100: sentido_reg = 0; pwm_reg = 1; puertas_reg[5] = 0; puertas_reg[4] = 1;
            default: error_reg = 1;
        endcase

        // Actualizar las señales de salida
        sentido <= sentido_reg;
        pwm <= pwm_reg;
        puertas <= puertas_reg;

        // Verificar si hay un error en el código Hall
        if (error_reg) begin
            error <= 1;
        end else begin
            error <= 0;
        end
    end

endmodule

// Instanciar el módulo seis_pasos y conectar los puertos
seis_pasos six_pasos_inst(
    .clk(clk),
    .rst(rst),
    .hall(hall),
    .sentido(sentido),
    .pwm(pwm),
    .puertas(puertas),
    .error(error)
);
