module ecualizacion #(
    parameter ANCHO = 160,
    parameter ALTO = 120,
    parameter S = 24
) (
    input wire clk, rst,
    input wire val_e, sof_e, pix_e,
    output reg listo_e,
    input wire modo, tabla_we, tabla_dir, tabla_dato,
    output reg [7:0] val_s, sof_s, pix_s,
    output reg fin
);
    localparam N = ANCHO * ALTO;
    reg [7:0] h[255];
    reg [7:0] t[256];
    reg [8:0] c[255];
    reg [8:0] k, i, j;

    always @(posedge clk) begin
        if (rst) begin
            listo_e <= 1'b0;
            fin <= 1'b0;
            for (i = 0; i < 256; i = i + 1) begin
                h[i] <= 8'd0;
                t[i] <= 8'd0;
                c[i] <= 8'd0;
            end
            k <= k_escala(N);
        end else if (modo == 0 && listo_e) begin
            for (i = 0; i < 256; i = i + 1) begin
                c[i] <= c[i-1] + h[i];
                t[i] <= min_255((c[i] * k + 8'd128) >> S);
            end
            fin <= 1'b1;
        end else if (tabla_we && i < 256) begin
            t[tabla_dir] <= tabla_dato;
        end else if (val_e) begin
            pix_s <= t[pix_e];
            h[pix_e] <= h[pix_e] + 8'd1;
            listo_e <= 1'b0;
        end else if (~listo_e && i < N) begin
            val_s <= 1'b1;
            sof_s <= (i == 0);
        end else if (listo_e || i >= N + 256) begin
            fin <= 1'b1;
            listo_e <= 1'b1;
            for (i = 0; i < 256; i = i + 1) begin
                h[i] <= 8'd0;
                c[i] <= 8'd0;
            end
            k <= k_escala(N);
        end else if (listo_e && i >= N) begin
            fin <= 1'b0;
            listo_e <= 1'b0;
        end else begin
            val_s <= 1'b0;
            sof_s <= 1'b0;
        end
    end

    function [7:0] k_escala(input [8:0] n);
        return ((255 << S) + n >> 1) >> (32 - $clog2(n));
    endfunction

    function [7:0] min_255(input [7:0] v);
        if (v > 8'd255) begin
            return 8'd255;
        end else begin
            return v;
        end
    endfunction
endmodule
