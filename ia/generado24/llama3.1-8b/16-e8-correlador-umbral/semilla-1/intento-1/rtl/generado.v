// Correlador_umbral.v
module correlador_umbral (
    input clk,
    input rst,
    input [LN-1:0] val,
    input signed [B-1:0] x,
    output reg listo,
    output signed [2*B+LN-1:0] y,
    output det
);

parameter LN = 6;
parameter B = 8;
parameter W = 2*B + LN;
parameter UMBRAL = 259416;

reg [(W-1):0] c; // coeficientes en una ROM síncrona

// Inicializa la ROM con los coeficientes
initial begin
    $readmemh("coef.hex", c);
end

always @(posedge clk) begin
    if (rst) begin
        listo <= 1'b0;
    end else begin
        // Mueve el bloque de muestra a la izquierda
        for (int i = W-1; i >= LN; i--) begin
            c[i] <= c[i-LN];
        end

        if (val) begin
            y <= {c[LN-1], x, c[0]} + y;
            det <= (y > UMBRAL);
            listo <= 1'b1;
        end else begin
            listo <= 1'b0;
        end
    end
end

// Mantén la salida det hasta el bloque siguiente
always @(posedge clk) begin
    if (!rst && val) begin
        det <= 1'b0;
    end
end

endmodule
