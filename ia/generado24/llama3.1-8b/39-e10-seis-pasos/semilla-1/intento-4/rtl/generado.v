module seis_pasos(
    input clk,
    input rst,
    input [2:0] hall, // {Ha, Hb, Hc}
    output reg sentido, // 0: par positivo; 1: par negativo
    output reg pwm, // trocea el transistor de arriba que conduce
    output reg [5:0] puertas, // {ah, al, bh, bl, ch, cl} registradas y error
    output reg error
);

reg [2:0] codigo_hall;

always @(posedge clk) begin
    if (rst) begin
        sentido <= 0;
        pwm <= 0;
        puertas <= 'b000000;
        error <= 0;
        codigo_hall <= 3'b000;
    end else begin
        // Calcular el código Hall actualizado y las señales de salida
        codigo_hall <= hall;

        case (codigo_hall)
            3'b001: begin
                sentido <= 1;
                pwm <= 1;
                puertas[5] <= 1;
                puertas[4] <= 0;
            end
            3'b010: begin
                sentido <= 0;
                pwm <= 1;
                puertas[5] <= 0;
                puertas[4] <= 1;
            end
            3'b011: begin
                sentido <= 0;
                pwm <= 1;
                puertas[5] <= 0;
                puertas[4] <= 1;
            end
            3'b100: begin
                sentido <= 0;
                pwm <= 1;
                puertas[5] <= 0;
                puertas[4] <= 1;
            end
            default: error <= 1;
        endcase

        // Actualizar las señales de salida
        if (error) begin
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

reg [2:0] codigo_hall_reg;

always @(posedge clk) begin
        // Calcular el código Hall actualizado y las señales de salida
        codigo_hall_reg <= hall;

        case (codigo_hall_reg)
            3'b001: begin
                sentido <= 1;
                pwm <= 1;
                puertas[5] <= 1;
                puertas[4] <= 0;
            end
            3'b010: begin
                sentido <= 0;
                pwm <= 1;
                puertas[5] <= 0;
                puertas[4] <= 1;
            end
            3'b011: begin
                sentido <= 0;
                pwm <= 1;
                puertas[5] <= 0;
                puertas[4] <= 1;
            end
            3'b100: begin
                sentido <= 0;
                pwm <= 1;
                puertas[5] <= 0;
                puertas[4] <= 1;
            end
            default: error <= 1;
        endcase

        // Actualizar las señales de salida
        if (error) begin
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
