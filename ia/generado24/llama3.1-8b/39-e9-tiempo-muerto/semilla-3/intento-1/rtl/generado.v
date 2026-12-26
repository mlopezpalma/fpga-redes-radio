// Módulo tiempo muerto
module tiempo_muerto #(parameter D = 50, CW = 6) (
    input clk,
    input rst,
    input [39:0] pwm,
    output reg alto,
    output reg bajo
);

    // Contador de ciclos sin conducir
    reg [CW-1:0] contador;

    always @(posedge clk)
        if (rst == 1'b1) begin
            alto <= 1'b0;
            bajo <= 1'b0;
            contador <= 'b0;
        end else begin
            // Cambio de PWM, reinicia el contador
            if (pwm != pwm_previo)
                contador <= 'b0;

            // Incrementa el contador en cada ciclo
            contador <= contador + 1;

            // Establece alto o bajo según el valor del contador y el PWM actual
            case ({contador[CW-1:0], pwm})
                {CW{1'b0}, 1'b0}: alto <= 'b0; bajo <= 'b1;
                {CW{1'b0}, 1'b1}: alto <= 'b1; bajo <= 'b0;
                {CW{1'b1}, 1'b1}: alto <= 'b1; bajo <= 'b0;
                default: alto <= 'b0; bajo <= 'b1;
            endcase
        end

    // Guarda el valor de PWM previo para compararlo en el siguiente ciclo
    reg [39:0] pwm_previo;

    always @(posedge clk)
        pwm_previo <= pwm;

endmodule
