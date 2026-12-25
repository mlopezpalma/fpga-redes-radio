// Módulo de CIC interpolador con N peines a la tasa baja y relleno con R-1 ceros,
// seguido de N integradores a la tasa alta.
module cic_int #(parameter R = 8, // Factor de aumento en el número de salidas por entrada
                         N = 3,   // Número de peines a la tasa baja
                         M = 1,   // Fator de multiplicación entre las entradas y los rellenos
                         WIN = 16,// Ancho de la ventana de entrada (bits)
                         WOUT = 16// Ancho de la salida (bits)
                      )(
    input  clk,        // Reloj
    input  rst,        // Síncrono, alto: reset del módulo
    input  [WIN-1:0] x,// Entrada con signo
    output reg y_val,  // Salida con signo (activa cada R salidas)
    output [WOUT-1:0] y// Salida con signo (activa cada R salidas)
);

// Registros de estado
reg [WIN-1:0] x_reg; // Entrada almacenada en el último ciclo

// Inicialización del módulo
initial begin
    rst = 1;
    #1 rst = 0;
end

// Proceso principal
always @(posedge clk) begin
    if (rst)
        begin
            x_reg <= '0;
            y_val <= '0;
        end
    else begin
        // Almacenar la entrada en el último ciclo
        x_reg <= x;

        // Calcular el valor de salida cada R entradas
        if ((x_reg ^ x) != 'z || (x == 16'd0 && x_reg == 16'd0)) begin
            y_val <= 1'b1;
            // Relleno con R-1 ceros
            for (int i = 0; i < R - 1; i++) begin
                // Integradores a la tasa alta
                if (i != 0) begin
                    x_reg <= x_reg + x_reg[N - 2:0];
                end

                // Escalar el valor de salida por la ganancia R^(N-1)*M^N
                y <= {y[WOUT-1], (x_reg >> (WOUT - SH))};
            end

            // Integradores a la tasa alta
            for (int i = 0; i < N; i++) begin
                x_reg <= x_reg + x_reg[N - 2:0];
            end

            // Escalar el valor de salida por la ganancia R^(N-1)*M^N
            y <= {y[WOUT-1], (x_reg >> (WOUT - SH))};
        end
    end
end

// Ganancia del escalado
parameter SH = N * log2_techo(R * M) - log2_teco(R);

// Función de logaritmo en base 2 con techo
function [31:0] log2_teco;
input [31:0] v;
begin
    if (v == 0)
        return 32'd-1;
    else begin
        log2_teco = ($clog2(v) + $signed($clog2(v)));
    end
end

// Función de envoltura para mantener los bits dentro del rango
function [31:0] envuelve;
input [31:0] v, b;
begin
    if (v > (1 << b))
        begin
            envuelve = v - (1 << b);
        end
    else begin
        envuelve = v;
    end
end

endmodule
