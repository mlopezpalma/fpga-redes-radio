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

function [15:0] calcular_fase (input signed [1:0] d);
    case (d)
        2'b00: return 16'd3;
        2'b01: return 16'd1;
        2'b11: return 16'd-1;
        2'b10: return 16'd-3;
    endcase
endfunction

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
            i <= calcular_fase(ai);
            q <= calcular_fase(aq);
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
