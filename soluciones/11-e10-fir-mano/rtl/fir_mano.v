// Ejercicio 11.10: el FIR de 11a escrito a mano, con la misma interfaz y II = 1.
// Usa la simetría h[k] = h[15-k]: 8 presumas y 8 productos; árbol de sumas.
module fir_hls (
    input  wire        clk,
    input  wire        rst,
    input  wire [15:0] x_dato,
    input  wire        x_valido,
    output wire        x_listo,
    output reg  [15:0] y_dato,
    output reg         y_valido,
    input  wire        y_listo
);
`include "fir_coef.vh"
    wire avanza = ~y_valido | y_listo;      // toda la cadena avanza o se congela
    assign x_listo = avanza;

    reg signed [15:0] linea [0:15];         // etapa 1: línea de retardo
    reg signed [16:0] pre [0:7];            // etapa 2: presumas simétricas
    reg signed [32:0] prod [0:7];           // etapa 3: productos (DSP)
    reg signed [34:0] s4 [0:3];             // etapas 4 a 6: árbol de sumas
    reg signed [35:0] s2 [0:1];
    reg signed [36:0] acc;
    reg [6:1] v;                            // validez de cada etapa
    wire signed [36:0] r = (acc + 37'sd16384) >>> 15;
    integer k;

    always @(posedge clk) begin
        if (rst) begin
            v <= 0;
            y_valido <= 1'b0;
            for (k = 0; k < 16; k = k + 1) linea[k] <= 0;
        end else if (avanza) begin
            if (x_valido) begin
                linea[0] <= x_dato;
                for (k = 1; k < 16; k = k + 1) linea[k] <= linea[k-1];
            end
            v <= {v[5:1], x_valido};
            y_valido <= v[6];
        end
        if (avanza) begin                   // datos sin reset: los guía la validez
            for (k = 0; k < 8; k = k + 1) begin
                pre[k]  <= linea[k] + linea[15-k];
                prod[k] <= pre[k] * coef(k);
            end
            for (k = 0; k < 4; k = k + 1) s4[k] <= prod[2*k] + prod[2*k+1];
            for (k = 0; k < 2; k = k + 1) s2[k] <= s4[2*k] + s4[2*k+1];
            acc <= s2[0] + s2[1];
            y_dato <= (r > 37'sd32767) ? 16'sh7fff :
                      (r < -37'sd32768) ? 16'sh8000 : r[15:0];
        end
    end
endmodule
