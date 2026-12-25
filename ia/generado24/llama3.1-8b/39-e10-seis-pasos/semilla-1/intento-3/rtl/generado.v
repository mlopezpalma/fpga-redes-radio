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
parameter NUM_SECTORES = 6;

// Variables para almacenar el código Hall y las señales de salida
reg [2:0] codigo_hall;
reg [1:0] sentido_reg;
reg pwm_reg;
reg [5:0] puertas_reg;
reg error_reg;

always @(posedge clk) begin
    if (rst) begin
        sentido <= 0;
        pwm <= 0;
        puertas <= 'b000000;
        error <= 0;
    end else begin
        // Calcular el código Hall actualizado y las señales de salida
        codigo_hall <= hall;

        case ({codigo_hall[2], codigo_hall[1], codigo_hall[0]})
            3'b001: begin
                sentido_reg = 1;
                pwm_reg = 1;
                puertas_reg[5] = 1;
                puertas_reg[4] = 0;
            end
            3'b010: begin
                sentido_reg = 0;
                pwm_reg = 1;
                puertas_reg[5] = 0;
                puertas_reg[4] = 1;
            end
            3'b011: begin
                sentido_reg = 0;
                pwm_reg = 1;
                puertas_reg[5] = 0;
                puertas_reg[4] = 1;
            end
            3'b100: begin
                sentido_reg = 0;
                pwm_reg = 1;
                puertas_reg[5] = 0;
                puertas_reg[4] = 1;
            end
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

        case ({codigo_hall_reg[2], codigo_hall_reg[1], codigo_hall_reg[0]})
            3'b001: begin
                sentido_reg = 1;
                pwm_reg = 1;
                puertas_reg[5] = 1;
                puertas_reg[4] = 0;
            end
            3'b010: begin
                sentido_reg = 0;
                pwm_reg = 1;
                puertas_reg[5] = 0;
                puertas_reg[4] = 1;
            end
            3'b011: begin
                sentido_reg = 0;
                pwm_reg = 1;
                puertas_reg[5] = 0;
                puertas_reg[4] = 1;
            end
            3'b100: begin
                sentido_reg = 0;
                pwm_reg = 1;
                puertas_reg[5] = 0;
                puertas_reg[4] = 1;
            end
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
