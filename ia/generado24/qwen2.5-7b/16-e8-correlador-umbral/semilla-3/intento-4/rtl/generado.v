module correlador_umbral #(parameter LN=6, B=8, W=2*B+LN, UMBRAL=259416) (
    input clk,
    input rst,
    input val,
    input signed [B-1:0] x,
    output reg y,
    output reg listo,
    output reg det
);
    localparam N = 2**LN;
    parameter U = (UMBRAL + (W>>1)) >> LN; // Umbral ajustado para la suma de W bits

    reg [W-1:0] sum;
    reg [LN-1:0] cnt;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            y <= 0;
            listo <= 0;
            det <= 0;
            cnt <= 0;
            sum <= 0;
        end else if (val) begin
            if (cnt < N-1) begin // Suma los primeros N-1 muestras
                sum <= sum + x * (x >> LN); // x * (x >> LN) para preservar signo y sumar correctamente
                cnt <= cnt + 1;
            end else if (cnt == N-1) begin // Suma la última muestra
                sum <= sum + x * (x >> LN);
                cnt <= 0; // Reinicia el contador para el próximo bloque
                if (sum > U) y <= sum; // Verifica si supera el umbral
            end
        end else if (cnt == N) begin // Listo en el tercer flanco tras la última muestra
            det <= y > U;
            listo <= 1;
            cnt <= 0;
        end else begin
            listo <= 0;
        end
    end
endmodule
