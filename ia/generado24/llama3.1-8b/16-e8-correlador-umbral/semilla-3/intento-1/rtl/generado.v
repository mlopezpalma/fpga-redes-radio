// Correlador de 16a con detector de umbral registrado
module correlador_umbral(
    input  wire clk, rst,
    input  wire val,
    input  signed [B-1:0] x,
    output reg y,
    output reg det,
    output reg listo
);

parameter LN = 6;
parameter B = 8;
parameter W = 2*B+LN;
parameter UMBRAL = 259416;

// Coeficientes del correlador en ROM síncrona
reg signed [W-1:0] c[W];
initial begin
    $readmemh("coef.hex", c);
end

// Registros de estado
reg bloque_actual = 0;
reg listo_anterior = 0;

always @(posedge clk) begin
    if (rst) begin
        bloque_actual <= 0;
        y <= 0;
        det <= 0;
        listo <= 0;
        listo_anterior <= 0;
    end else begin
        if (val && ~bloque_actual) begin
            // Leer coeficientes del ROM síncrona
            c[W-1] = c[B-1];
            y <= 0;
            det <= 0;
            bloque_actual <= 1;
            listo <= 0;
        end else if (val && bloque_actual) begin
            // Procesar la muestra actual
            y <= y + c[B-1]*x;
            det <= det + (y > UMBRAL);
            bloque_actual <= bloque_actual + 1;
            listo <= det;
            listo_anterior <= listo;
        end else if (~val && bloque_actual) begin
            // Final del bloque actual
            y <= 0;
            det <= 0;
            bloque_actual <= 0;
            listo <= 0;
            listo_anterior <= 0;
        end
    end
end

// Salida de la suma del bloque
assign y = {W{y[W-1]}}[LN-1:0];

endmodule
