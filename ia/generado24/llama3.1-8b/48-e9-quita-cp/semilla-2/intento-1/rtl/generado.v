module quita_cp (
    input clk,
    input rst,
    input signed [15:0] ent_val,
    input signed [15:0] ent_re,
    input signed [15:0] ent_im,

    output reg signed [15:0] sal_val,
    output reg [5:0] sal_k,
    output reg signed [15:0] sal_re,
    output reg signed [15:0] sal_im
);

// Constantes
parameter N = 64;
parameter CP = 16;

reg [N-1:0] re_temp, im_temp; // Temporales para FFT

always @(posedge clk) begin
    if (rst) begin
        // Reset a cero las salidas
        sal_val <= 0;
        sal_k <= 0;
        sal_re <= 0;
        sal_im <= 0;

        re_temp <= {N{1'b0}};
        im_temp <= {N{1'b0}};
    end else begin
        // Contador de muestras válidas por símbolo
        if (ent_val != 16'd0) begin
            // Descarta las muestras del prefijo cíclico
            if (CP > $signed(ent_val)) begin
                re_temp <= {re_temp[N-1], ent_re};
                im_temp <= {im_temp[N-1], ent_im};

                sal_k <= sal_k + 6'd1;
                sal_val <= sal_val + ent_val;
                sal_re <= sal_re + (ent_re * N) / CP;
                sal_im <= sal_im + (ent_im * N) / CP;

            end
        end
    end
end

// FFT de 64 puntos (modelo de 28a)
assign {sal_re, sal_im} = fft64.re_out[N-1:0],
           fft64.im_out[N-1:0];

fft64 fft64 (
    .clk(clk),
    .rst(rst),
    .ent_val(re_temp[N-1]),
    .ent_re(im_temp[N-1]),
    .ent_im(16'd0) // No se usa la parte imaginaria
);

endmodule
