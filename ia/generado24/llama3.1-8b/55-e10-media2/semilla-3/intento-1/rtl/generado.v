module media2 #(parameter ANCHO = 26, parameter C = 4)
    (
        input clk,
        input rst,
        input val_e,
        input sof_e,
        input [8*C-1:0] pix_e,

        output reg val_s,
        output reg sof_s,
        output reg [8*C-1:0] pix_s
    );

    reg [15:0] sum[2*C-1:0];
    reg [7:0] line_sum[C-1:0];

    always @(posedge clk) begin
        if (rst) begin
            val_s <= 0;
            sof_s <= 0;
            pix_s <= 0;
            for (int i = 0; i < C; i++) begin
                sum[i] <= 0;
                line_sum[i] <= 0;
            end
        end else if (val_e) begin
            for (int i = 0; i < C; i++) begin
                line_sum[i] <= pix_e[8*i+7:8*i];
            end

            // procesar píxeles cada 2 líneas
            if (sof_e) begin
                sof_s <= 1;
                for (int i = 0; i < C; i++) begin
                    sum[i] <= line_sum[i] + pix_e[8*i+7:8*i];
                end
                val_s <= 1;

                // procesar píxeles cada 2 columnas
                if ((pix_e[2*C-1:2*C-8]) == sof_e) begin
                    for (int i = 0; i < C; i++) begin
                        pix_s[8*i+7:8*i] <= (sum[i] + line_sum[i] + 2) >> 2;
                    end
                end

            // procesar píxeles cada línea
            end else if ((pix_e[1:0]) == sof_e) begin
                for (int i = 0; i < C; i++) begin
                    line_sum[i] <= line_sum[i] + pix_e[8*i+7:8*i];
                end

                // procesar píxeles cada columna
            end else if ((pix_e[C-1:2*C-C]) == sof_e) begin
                for (int i = 0; i < C; i++) begin
                    sum[i] <= line_sum[i] + pix_e[8*i+7:8*i];
                end

                // procesar píxeles cada 2 columnas
            end else if ((pix_e[2*C-1:2*C-C]) == sof_e) begin
                for (int i = 0; i < C; i++) begin
                    pix_s[8*i+7:8*i] <= (sum[i] + line_sum[i] + 2) >> 2;
                end

        end
    end

endmodule
