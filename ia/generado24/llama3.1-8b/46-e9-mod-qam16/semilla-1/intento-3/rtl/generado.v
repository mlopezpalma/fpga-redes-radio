// Módulo mod_qam16: modulador de 46a para 16-QAM con d[3:0] (dos bits por eje) y el Gray por eje
module mod_qam16 (
    input clk, // Reloj sincrono
    input rst, // Reset sincrono (alto)
    input [3:0] d, // Datos de entrada (dos bits por eje)
    input pide, // Solicitud de datos (1 cuando se lee)
    output reg signed [15:0] i, q, // Fases con signo de 16 bits
    output iq_val // Valor de salida del IQ
);

// Mapeo Gray de 16 puntos
parameter NIVEL = {
    4'd00: 3,
    4'd01: 1,
    4'd11: -1,
    4'd10: -3
};

// FIR de hdl/26a-fir como filtro de raíz de coseno alzado (cambiar parámetros sin tocar 26a)
module fir (
    input signed [15:0] x, // Entrada del FIR
    output signed [15:0] y // Salida del FIR
);

// Implementación del FIR (no se muestra para brevedad)
endmodule

// Módulo principal
initial begin
    // Inicialización de los registros
    i = 16'd0;
    q = 16'd0;
    iq_val = 1'b0;

    // Sincronización con el reloj
    always @(posedge clk) begin
        if (rst == 1) begin
            // Reset sincrono
            i <= 16'd0;
            q <= 16'd0;
            iq_val <= 1'b0;
        end else if (pide == 1) begin
            // Leer datos de entrada
            ai, aq = mapea(d);
            y = fir(rellena(ai), COEF, FRAC); // Cambie la asignación para que sea correcta
            i <= y; // Ahora se asigna correctamente el valor de y a i
            q <= y; // Y también a q
            iq_val <= 1'b0;
        end else begin
            // No hacer nada
        end
    end

endmodule

// Funciones de ayuda
function [1:0] mapea (input [3:0] d);
    case (d)
        4'd00: return 2'b00;
        4'd01: return 2'b01;
        4'd11: return 2'b11;
        4'd10: return 2'b10;
    endcase
endfunction

function [15:0] rellena (input signed [1:0] d);
    case (d)
        2'b00: return 16'd3;
        2'b01: return 16'd1;
        2'b11: return 16'd-1;
        2'b10: return 16'd-3;
    endcase
endfunction

// Constantes y parámetros
parameter COEF = { // Coeficientes del FIR (no se muestran para brevedad)
    16'd0, 16'd0, 16'd0, 16'd0,
    16'd0, 16'd0, 16'd0, 16'd0
};

parameter FRAC = { // Fracciones del FIR (no se muestran para brevedad)
    16'd0, 16'd0, 16'd0, 16'd0,
    16'd0, 16'd0, 16'd0, 16'd0
};
