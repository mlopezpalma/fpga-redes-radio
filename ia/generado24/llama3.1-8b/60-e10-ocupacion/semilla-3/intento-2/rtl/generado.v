// Módulo para calcular la ocupación de cada canal en grupos de 2^K máscaras
module ocupacion (
    input clk, rst,
    input [C-1:0] ocu_val,
    input [C-1:0] ocu_mask,

    output reg sal_val,
    output reg [3:0] sal_c,
    output reg [K:0] sal_n
);

// Parámetros del módulo
parameter C = 15;
parameter K = 8;

// Registros para almacenar los contadores de cada canal
reg [C-1:0] cnt [0:C-1];

// Contador para el grupo actual
reg [K:0] grp_cnt;

// Síncrono con el reloj
always @(posedge clk) begin
    if (rst) begin
        // Reset todos los contadores y el contador del grupo
        for (int i = 0; i <= C-1; i++) begin
            cnt[i] = 0;
        end
        grp_cnt = 0;
    end else begin
        // Actualizar los contadores de acuerdo a la máscara actual
        for (int i = 0; i < C; i++) begin
            if (ocu_val[i]) begin
                cnt[C-1-i] <= cnt[C-1-i] + ocu_mask[C-1-i];
            end else begin
                cnt[C-1-i] <= cnt[C-1-i];
            end
        end

        // Verificar si se ha completado un grupo
        if (grp_cnt == (1 << K) - 1) begin
            // Sacar los contadores del grupo actual
            sal_val = 0;
            sal_c = 0;
            for (int i = 0; i < C; i++) begin
                sal_c[i/4] = cnt[C-1-i];
                sal_val = sal_val + cnt[C-1-i];
            end

            // Reiniciar el contador del grupo y actualizar la máscara para el siguiente grupo
            grp_cnt <= 0;
        end else begin
            // Incrementar el contador del grupo
            grp_cnt <= grp_cnt + 1;
        end
    end
end

// Salidas registradas
always @* begin
    sal_n = grp_cnt;
end

endmodule
