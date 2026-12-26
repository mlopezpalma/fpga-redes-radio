module ocupacion #(parameter C=15, K=8)
(
    input clk,
    input rst,
    input [C-1:0] ocu_val,
    input [C-1:0] ocu_mask,
    output reg [C-1:0] sal_val,
    output reg [3:0] sal_c,
    output reg [K:0] sal_n
);

reg [(2**K)-1:0][C-1:0] contadores;
reg [(2**K)-1:0][C-1:0] nuevos_contadores;

reg [31:0] i, j;

always @(posedge clk) begin
    if (rst) begin
        for (i = 0; i < C; i++) begin
            contadores[i] <= '{(2**K){1'b0}};
        end
        sal_val <= 0;
        sal_c <= 0;
        sal_n <= 0;
    end else begin
        for (i = 0; i < C; i++) begin
            if (ocu_mask[i]) begin
                nuevos_contadores[i] <= contadores[i];
                for (j = K-1; j >= 0; j--) begin
                    if ((1 << j) & ocu_val[i]) begin
                        nuevos_contadores[i][j] <= contadores[i][j] + 1;
                    end else begin
                        nuevos_contadores[i][j] <= contadores[i][j];
                    end
                end
            end else begin
                for (j = K-1; j >= 0; j--) begin
                    if ((1 << j) & ocu_val[i]) begin
                        nuevos_contadores[i][j] <= 1;
                    end else begin
                        nuevos_contadores[i][j] <= 0;
                    end
                end
            end
        end

        contadores <= nuevos_contadores;

        sal_c <= 0;
        for (i = C-1; i >= 0; i--) begin
            if (contadores[i][K-1]) begin
                sal_n[0] <= sal_n[0] + 1;
                sal_val[i] <= contadores[i][K-1];
                sal_c[3-i] <= sal_c[3-i] + 1;
                for (j = K-2; j >= 0; j--) begin
                    if (contadores[i][j]) begin
                        sal_n[j+1] <= sal_n[j+1] + 1;
                        contadores[i][j] <= 0;
                    end else begin
                        contadores[i][j] <= contadores[i][j];
                    end
                end
            end else begin
                for (j = K-2; j >= 0; j--) begin
                    if (contadores[i][j]) begin
                        sal_n[j+1] <= sal_n[j+1] + 1;
                        contadores[i][j] <= 0;
                    end else begin
                        contadores[i][j] <= contadores[i][j];
                    end
                end
            end
        end

    end
end

endmodule
