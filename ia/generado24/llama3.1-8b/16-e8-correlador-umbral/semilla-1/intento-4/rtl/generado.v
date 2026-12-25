// Correlador_umbral.v
module correlador_umbral (
    input clk,
    input rst,
    input [LN-1:0] val,
    input signed [B-1:0] x,
    output reg listo,
    output reg signed [(2*B+LN)-1:0] y_out, // salida del correlador
    output reg det_out // detector de umbral
);

parameter LN = 6;
parameter B = 8;
parameter W = 2*B + LN;
parameter UMBRAL = 259416;

reg [(W-1):0] c; // coeficientes en una ROM síncrona

// Inicializa la ROM con los coeficientes
initial begin
    $readmemh("coef.hex", c); // inicializa la ROM con los coeficientes
end

always @(posedge clk) begin
    if (rst) begin
        listo <= 1'b0;
        y_out <= 0;
        det_out <= 1'b0;
    end else begin
        // Mueve el bloque de muestra a la izquierda
        for (int i = W-1; i >= LN; i--) begin
            c[i] <= c[i-LN];
        end

        if (val) begin
            y_out <= {c[LN-1], x, c[0]} + y_out;
            det_out <= (y_out > UMBRAL);
            listo <= 1'b1;
        end else begin
            listo <= 1'b0;
        end
    end
end

// Mantén la salida det hasta el bloque siguiente
always @(posedge clk) begin
    if (!rst && val) begin
        det_out <= 1'b0;
    end
end

assign y = y_out; // asigna la salida del correlador a la salida del módulo
assign det = det_out; // asigna el detector de umbral a la salida del módulo

// Agrega un reloj para que la simulación no termine prematuramente
always @(posedge clk) begin
    #1000;
end

endmodule
