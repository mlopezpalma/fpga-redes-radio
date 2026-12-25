// Módulo mod_qam16: modulador de 46a para 16-QAM con d[3:0] (dos bits por eje) y el Gray por eje
module mod_qam16 #(
    parameter L = 4 // Número de muestras por símbolo
)(
    input clk, // Reloj sincrono
    input rst, // Reset sincrono (alto)
    input [3:0] d, // Datos de entrada (dos bits por eje)
    input pide, // Solicitud de datos (1 cuando se lee)
    output reg signed [15:0] i, q, // Fases con signo de 16 bits
    output iq_val // Valor de salida del IQ
);

// Mapeo Gray de 16 puntos
parameter NIVEL = {
    0b00: 3,
    0b01: 1,
    0b11: -1,
    0b10: -3
};

// FIR de hdl/26a-fir como filtro de raíz de coseno alzado (cambiar parámetros sin tocar 26a)
module fir #(
    parameter L = 4 // Número de muestras por símbolo
)(
    input signed [15:0] x, // Entrada del FIR
    output signed [15:0] y // Salida del FIR
);

// Implementación del FIR (no se muestra para brevedad)
endmodule

// Módulo principal
initial begin
    // Inicialización de los registros
    i = 0;
    q = 0;
    iq_val = 0;

    // Sincronización con el reloj
    always @(posedge clk) begin
        if (rst == 1) begin
            // Reset sincrono
            i <= 0;
            q <= 0;
            iq_val <= 0;
        end else if (pide == 1) begin
            // Leer datos de entrada
            ai, aq = mapea(d);
            i <= fir(rellena(ai), COEF, FRAC);
            q <= fir(rellena(aq), COEF, FRAC);
            iq_val <= 0;
        end else begin
            // No hacer nada
        end
    end

endmodule
