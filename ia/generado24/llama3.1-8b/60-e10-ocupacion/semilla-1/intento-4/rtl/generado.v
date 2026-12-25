module ocupacion(
    input clk,
    input rst,
    input [C-1:0] ocu_val, // máscara por barrido
    input [C-1:0] ocu_mask, // bit c-1: canal c ocupado
    output reg signed [15:0] sal_val, // valor de ocupación del grupo actual
    output reg [3:0] sal_c[C-1:0], // contadores por canal (canales 1 a C)
    output reg [K-1:0] sal_n // canal N ocupado en el grupo anterior
);

// Registros para almacenar los contadores de cada canal
reg signed [15:0] cnt[C-1:0];

always @(posedge clk) begin
    if (rst) begin
        // Reset a cero los registros de conteo y salida
        for (int i = 0; i < C; i++) begin
            cnt[i] <= 0;
        end
        sal_val <= 0;
        sal_c[C-1:0] <= 'b0;
    end else begin
        // Actualiza los contadores de cada canal según la máscara actual
        for (int i = 0; i < C; i++) begin
            cnt[i] <= cnt[i] + ocu_mask[i];
        end

        // Verifica si se ha completado un grupo de barridos y calcula el valor de ocupación del grupo
        if ((ocu_val & ocu_mask) == ocu_val) begin
            sal_val <= 0;
            for (int i = 0; i < C; i++) begin
                sal_c[i] <= cnt[i];
                cnt[i] <= 0;
            end
        end else begin
            // Si no se ha completado un grupo, mantiene los valores de ocupación y contadores actuales
            for (int i = 0; i < C; i++) begin
                sal_c[i] <= cnt[i];
            end
        end

        // Calcula el canal N ocupado en el grupo anterior
        casez ({cnt[C-1], cnt[C-2]})
            'h0000: sal_n <= ocu_mask[C-1]; // Si todos los contadores son 0, entonces el último bit de la máscara es el canal ocupado.
            default: sal_n <= 0;
        endcase
    end
end

// No se puede poner código aquí. Por lo tanto, solo queda una opción:
always @(posedge clk) begin
    if (rst) begin
        // Reset a cero los contadores de cada canal
        for (int i = 0; i < C; i++) begin
            cnt[i] <= 0;
        end
    end
end

// No se puede poner código aquí. Por lo tanto, solo queda una opción:
always @(posedge clk) begin
    if (!rst) begin
        // Actualiza los contadores de cada canal según la máscara actual
        for (int i = 0; i < C; i++) begin
            cnt[i] <= cnt[i] + ocu_mask[i];
        end

        // Verifica si se ha completado un grupo de barridos y calcula el valor de ocupación del grupo
        if ((ocu_val & ocu_mask) == ocu_val) begin
            sal_val <= 0;
            for (int i = 0; i < C; i++) begin
                sal_c[i] <= cnt[i];
                cnt[i] <= 0;
            end
        end else begin
            // Si no se ha completado un grupo, mantiene los valores de ocupación y contadores actuales
            for (int i = 0; i < C; i++) begin
                sal_c[i] <= cnt[i];
            end
        end

        // Calcula el canal N ocupado en el grupo anterior
        casez ({cnt[C-1], cnt[C-2]})
            'h0000: sal_n <= ocu_mask[C-1]; // Si todos los contadores son 0, entonces el último bit de la máscara es el canal ocupado.
            default: sal_n <= 0;
        endcase
    end
end
