module ocupacion #(
    parameter C = 15,
    parameter K = 8
) (
    input clk,
    input rst,
    input [C-1:0] ocu_val, // Máscara actual
    input [C-1:0] ocu_mask, // Bit c-1: canal c ocupado
    output reg sal_val,
    output reg [3:0] sal_c,
    output reg [K:0] sal_n
);

reg [C-1:0] cnt[C];
integer i, j;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        for (i = 0; i < C; i = i + 1) begin
            cnt[i] <= 0;
        end
        sal_val <= 0;
        sal_c <= 4'b0000;
        sal_n <= 9'b000000000;
    end else begin
        integer g, mask_cnt;
        g = 1 << K;

        // Inicializar sal_val y sal_c al inicio de cada grupo
        for (i = 0; i < C; i = i + 1) begin
            if ((i / g) == (i + 1) / g) begin
                sal_val <= 0;
                sal_c <= 4'b0000;
            end else begin
                sal_val <= 1;
                sal_c <= {sal_c[2:0], sal_n[K]};
            end
        end

        // Contar la ocupación para cada canal en el grupo actual
        for (i = 0; i < C; i = i + 1) begin
            if ((i / g) == (i + 1) / g) begin
                mask_cnt = 0;
                for (j = 0; j < g; j = j + 1) begin
                    if (ocu_val[i * g + j]) begin
                        mask_cnt <= mask_cnt + cnt[ocu_mask[i * g + j]];
                    end
                end
                sal_n <= {sal_n[K-1:0], mask_cnt};
            end else begin
                for (j = 0; j < g; j = j + 1) begin
                    if (ocu_val[i * g + j]) begin
                        cnt[ocu_mask[i * g + j]] <= cnt[ocu_mask[i * g + j]] + 1;
                    end
                end
            end
        end
    end
end

endmodule
