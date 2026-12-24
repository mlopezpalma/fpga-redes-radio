module cfar(
    input  logic clk,
    input  logic rst,
    output logic det_val, det_k,
    output logic [WP-1:0] ent_pot,
    input  logic [WP-1:0] ent_val,
    input  logic [N-1:0] ent_k,
    output logic ocupado, ocu_mask
);

    // RAM para los bins (celda y referencias)
    reg [N-1:0] bin_celda;
    reg [(2*H+1)*N-1:0][WP-1:0] bin_referencias;

    // Búfer de la decisión
    reg det_bin;
    reg [FT-1:0] det_val_bin, det_k_bin;

    // Máscara del canal c
    logic [(C-1)*CB : 0] ocu_mask_c;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            bin_celda <= 0;
            bin_referencias <= 0;
        end else begin
            // Almacenar los bins en la RAM
            bin_celda[ent_k] <= ent_val;
            for (int i = 0; i < (2*H+1); ++i) begin
                int idx = ((ent_k + i - G) % N);
                bin_referencias[idx][WP-1:0] <= ent_val;
            end

            // Decidir para el bin actual
            if (ent_k == N-1) begin
                det_bin <= 1'b0;
                for (int k = KMIN; k <= KMAX; ++k) begin
                    int idx_celda = (k % N);
                    logic [WP-1:0] celda, ref;
                    celda <= bin_celda[idx_celda];
                    ref <= 0;
                    for (int i = 1; i <= H; ++i) begin
                        int idx_ref = ((idx_celda + i - G) % N);
                        ref |= bin_referencias[idx_ref][WP-1:0];
                    end
                    if ((celda << FT) > TQ * ref) begin
                        det_bin <= 1'b1;
                        det_val_bin <= celda[FT-1:0];
                        det_k_bin <= k;
                    end
                end

                // Actualizar la máscara del canal c
                for (int c = 1; c <= C; ++c) begin
                    ocu_mask_c[(c-1)*CB : 0] <= 0;
                    if ((det_val_bin == det_k_bin && det_k_bin >= CB*c - 1 && det_k_bin < CB*c + 1)
                        || (det_val_bin != det_k_bin && det_k_bin >= CB*c - 1 && det_k_bin < CB*c + 1)) begin
                        ocu_mask_c[(c-1)*CB : 0] <= 1;
                    end
                end

                // Actualizar la salida
                ocupado <= 1'b1;
                ocu_mask <= {ocu_mask_c, (det_val_bin << FT)};
            end else begin
                det_bin <= 1'b0;
                ocupado <= 1'b0;
            end
        end
    end

endmodule
