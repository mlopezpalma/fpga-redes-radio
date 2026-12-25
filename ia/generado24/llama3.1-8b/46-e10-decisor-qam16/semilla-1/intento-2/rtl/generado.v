// Módulo que implementa el decisor QAM16 con filtro adaptado de 46 bits.
module decisor_qam16(
    input clk,
    input rst, // Síncrono, alto.
    input [15:0] zi, // Entrada de signo de 16 bits.
    input [15:0] zq, // Entrada de signo de 16 bits.
    input [15:0] umbral, // Umbral sin signo.
    output reg [3:0] d, // Salida con 4 bits.
    output reg d_val, // Valor del bit bajo en la salida d.
    output zi_valid, // Entrada válida.
    output zq_valid, // Entrada válida.
    output d_valid // Salida válida.
);

// Registros para almacenar los valores de entrada y salida.
reg [15:0] zi_reg;
reg [15:0] zq_reg;

// Registros para almacenar el valor del bit bajo en la salida d.
reg [3:0] d_reg;

// Registros para indicar si las entradas están válidas.
reg zi_valid_reg, zq_valid_reg;

// Registros para indicar si la salida está válida.
reg d_valid_reg;

// Función que calcula el valor del bit alto en la salida d.
function [3:0] calc_d_val;
    input [15:0] zi, zq;
    begin
        // El bit alto es el signo de los bits de entrada.
        if (zi[15]) return 8; // Si el bit alto de zi es -1.
        else if (~zi[15]) return 0; // Si el bit alto de zi es +1.
        else if (zq[15]) return 2; // Si el bit alto de zq es -1.
        else return 4; // Si el bit alto de zq es +1.
    end
endfunction

// Función que calcula el valor del bit bajo en la salida d.
function [3:0] calc_d_val_bit;
    input [15:0] zi, umbral;
    begin
        // El bit bajo es 1 si la magnitud de los bits de entrada es menor que el umbral.
        if ($signed(zi) < $signed(umbral)) return 1; // Si la magnitud de zi es menor que el umbral.
        else return 0; // De lo contrario, el bit bajo es 0.
    end
endfunction

// Instancia del decisor QAM16 con filtro adaptado de 46 bits.
always @(posedge clk) begin
    if (rst) begin
        zi_reg <= 0;
        zq_reg <= 0;
        d_reg <= 0;
        zi_valid_reg <= 1'b0;
        zq_valid_reg <= 1'b0;
        d_valid_reg <= 1'b0;
    end else begin
        zi_reg <= zi;
        zq_reg <= zq;
        
        // Calcula el valor del bit alto en la salida d.
        d[3:0] <= calc_d_val(zi_reg, zq_reg);
        
        // Calcula el valor del bit bajo en la salida d.
        d[3:0][1] <= calc_d_val_bit(zi_reg, umbral);
        
        // Indica si las entradas están válidas.
        zi_valid_reg <= ($signed(zi_reg) == -32768) ? 1'b1 : 1'b0;
        zq_valid_reg <= ($signed(zq_reg) == -32768) ? 1'b1 : 1'b0;
        
        // Indica si la salida está válida.
        d_valid_reg <= zi_valid_reg && zq_valid_reg;
    end
end

// Salidas del módulo.
assign d_val = d[3:0][1];
assign zi_valid = zi_valid_reg;
assign zq_valid = zq_valid_reg;
assign d_valid = d_valid_reg;

endmodule
