module neurona(
    input clk,
    input rst,

    // Salidas de la neurona
    output reg [BX-1:0] y,

    // Entradas de la neurona
    input [BX-1:0] x,  // Entrada sin signo
    input [BW-1:0] w,  // Entrada con signo
    input sesgo,       // Sesgo

    // Parámetros de la neurona
    input [BM-1:0] m0,   // Multiplicador M
    input [7:0] desp     // Desplazamiento,

    output reg val_sal  // Salida de la neurona
);

// Variables internas
reg [WA-1:0] acc;  // Acumulador
reg [BM-1:0] prod; // Producto por m0
reg [7:0] t;   // Resultado del desplazamiento
reg [BX-1:0] r;   // Redondeo y recorte

// Comportamiento de la neurona
always @(posedge clk) begin
    if (rst) begin
        val_sal <= 0;
        acc <= 0;
        prod <= 0;
        t <= 0;
        r <= 0;
    end else begin
        // Etapa 1: producto x·w
        if ((val && primero) || ultimo) begin
            acc <= (acc + x * w);
        end

        // Etapa 2: acumulador
        if (ultimo) begin
            prod <= (acc * m0);
        end

        // Etapa 3: producto por m0
        if ((val && primero) || fin2) begin
            t <= (prod >> (desp - 1));
        end

        // Etapa 4: desplazamiento
        r <= ((t + 1) >> 1);

        // Etapa 5: redondeo y recorte
        if (val_sal) begin
            val_sal <= 1;
            y <= min(max(r, 0), (1 << BX) - 1);
        end
    end
end

// Comportamiento de los puertos de salida
reg primero; // Variable para almacenar el primer valor de 'val'
reg ultimo;  // Variable para almacenar el último valor de 'val'

always @(posedge clk) begin
    if (rst) begin
        primero <= 0;
        ultimo <= 0;
    end else begin
        primero <= val & ~ultimo;
        ultimo <= val & ~primero;
    end
end

assign val_sal = ((val && primero) || ultimo);

endmodule
