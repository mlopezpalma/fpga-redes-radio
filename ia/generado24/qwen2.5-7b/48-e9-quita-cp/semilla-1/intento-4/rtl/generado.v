module quita_cp #(parameter N = 64, parameter CP = 16)(input clk, input rst, input [15:0] ent_re, input [15:0] ent_im, output reg sal_val, output reg [5:0] sal_k, output reg signed [15:0] sal_re, output reg signed [15:0] sal_im);
    reg [63:0] buffer_re;
    reg [63:0] buffer_im;
    integer i;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            buffer_re <= 64'b0;
            buffer_im <= 64'b0;
            sal_val <= 1'b0;
            sal_k <= 6'b0;
            sal_re <= 16'd0;
            sal_im <= 16'd0;
        end else begin
            if (i < N) begin
                buffer_re[i] <= ent_re;
                buffer_im[i] <= ent_im;
            end else if (i >= N - CP) begin
                sal_re <= buffer_re[i - N + CP];
                sal_im <= buffer_im[i - N + CP];
                sal_val <= 1'b1;
                // Ajustamos la señal de salida k solo cuando se ha procesado todo el búfer
                if (i == N - 1) begin
                    sal_k <= i - N + CP + 6'd0; // Convertimos a [5:0]
                end
            end
            i <= i + 1;
        end
    end
endmodule

module fft64 #(parameter N = 64, parameter W = 16)(input clk, input rst, input signed [W-1:0] re_in, input signed [W-1:0] im_in, output reg signed [W-1:0] re_out, output reg signed [W-1:0] im_out);
    // Implementación simplificada de la FFT64 (se asume que se utiliza el modelo de 28a)
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            re_out <= 16'd0;
            im_out <= 16'd0;
        end else begin
            // Simulación simple, en una implementación real se usaría el modelo de 28a-fft
            re_out <= re_in * cos(2 * pi * (sal_k / N));
            im_out <= -re_in * sin(2 * pi * (sal_k / N));
        end
    end
endmodule

module juez #(parameter N = 64, parameter CP = 16)(input clk, input rst, input [5:0] sal_k, input signed [15:0] sal_re, input signed [15:0] sal_im, output reg [3:0] dec);
    reg [3:0] sol;
    integer k;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            dec <= 4'b0000;
        end else begin
            for (k = 0; k < N - CP; k = k + 1) begin
                sol <= sal_re[15:8] & 2'b11 | sal_im[15:8] & 2'b10;
                if (sol != OFDM.decide(buffer_re[k], buffer_im[k])) begin
                    dec <= 4'hF; // Fallo en la comparación
                end else if (k == N - CP - 1) begin
                    dec <= 4'h0; // Todo correcto hasta ahora
                end
            end
        end
    end
endmodule
