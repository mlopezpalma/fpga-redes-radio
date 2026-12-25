module correlador_binario(
    input clk,
    input rst_sync,
    output val,
    input signed [B-1:0] x,
    output signed [W-1:0] y
);

// Parámetros
parameter LN = 6;
parameter B = 8;
parameter W = B + LN + 1;

// Registros
reg [LN-1:0] coef; // Coeficientes del chirp de 16a
reg [W-1:0] sum;   // Suma acumulada
reg ready;         // Flag para indicar que se ha procesado un bloque completo

initial begin
    coef = '0;
    for (int i = 0; i < LN; i++) begin
        coef[i] = signos(i);
    end
end

always @(posedge clk) begin
    if (rst_sync) begin
        val <= 1'b0;
        y <= '0;
        sum <= '0;
        ready <= 1'b0;
    end else begin
        // Procesar nueva muestra
        if (val) begin
            // Actualizar suma acumulada
            sum <= sum + ((coef[LN-1] == 1'b1) ? -x : x);
            val <= 1'b0;

            // Verificar si se ha procesado un bloque completo
            if ((sum >= 'd128 && sum < 'd12800000) || (sum < '-d128 && sum > '-d12800000)) begin
                y <= sum;
                ready <= 1'b1;
            end else if ((sum >= '-d12800000 && sum < '-d128) || (sum < 'd128 && sum > 'd12800000)) begin
                y <= -sum;
                ready <= 1'b1;
            end else begin
                ready <= 1'b0;
            end
        end
    end
end

// Función para calcular el signo del chirp de 16a
function int signos(int k);
    return (int'(floor(a * cos(3.14159265359 * k * k / N) + 0.5)) < 0 ? 1 : 0);
endfunction

// Parámetros internos
parameter a = 120;
parameter N = 64;

assign val = ready; // Indicar cuando se ha procesado un bloque completo

endmodule
