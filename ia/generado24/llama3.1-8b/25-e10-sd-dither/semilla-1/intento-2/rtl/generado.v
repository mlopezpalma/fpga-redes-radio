// Módulo que implementa el sigma-delta con dither de primer orden
module sd_dither(
    input clk, rst,
    input [W-1:0] x, // Entrada con signo
    output logic y  // Salida del cuantificador (un bit)
);

parameter W = 16;  // Número de bits de la entrada
parameter G = 5;   // Número de bits del integrador
parameter DB = 17; // Número de bits del dither

logic [W+G-1:0] w1; // Integrador con signo
logic [DB-1:0] lfsr; // LFSR de 32 bits
logic [W+G-1:0] y_int; // Salida intermedia del cuantificador (sin signo)

// Función de envoltura para el integrador con signo
function logic [W+G-1:0] envuelve;
    input logic [W+G-1:0] v; // Entrada del integrador con signo
    output logic [W+G-1:0] res; // Salida del integrador con signo
    
    localparam m = 1 << (W + G);
    
    begin
        res = ((v + (m >> 1)) % m) - (m >> 1);
    end
endfunction

// Comportamiento sincronizado por el reloj clk
always @(posedge clk or posedge rst) begin
    if (rst) begin
        w1 <= 0;
        lfsr <= 1;
    end else begin
        // Generación del dither uniforme de DB bits con signo
        lfsr <= {lfsr[DB-2:0], lfsr[DB-1] ^ (lfsr[31] & (1 << DB))};
        
        // Integrador con signo
        w1 <= envuelve(w1 + int'(x[W-1]) - (y_int[W+G-1]), W+G);
        
        // Cuantificador sin signo
        y_int <= {w1[G-1:0], 1'b1};
    end
end

// Comportamiento sincronizado por el reloj clk para la salida del cuantificador
always @(posedge clk or posedge rst) begin
    if (rst) begin
        y <= 1'b0;
    end else begin
        // Cuantificador con signo
        y <= (y_int[W+G-1] == 1'b1) ? 1'b1 : 1'b0;
    end
end

endmodule
