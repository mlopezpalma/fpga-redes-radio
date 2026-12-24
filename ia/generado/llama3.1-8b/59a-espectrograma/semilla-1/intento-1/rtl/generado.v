// Módulo Spectrograma
module Spectrograma (
    input  wire [15:0] x,
    input  wire ent_val,
    output reg [7:0] bandas,
    output reg [3:0] E
);

// Constantes y tipos de datos
localparam Hann_size = 17;
typedef logic [Hann_size-1:0] Hann_t;

// Módulo para la función de ventana Hanning
module Hann (
    input  wire [15:0] x,
    output reg Hann_t hann
);
    assign hann = {hann.hex[Hann_size-1], (x * hann.hex[Hann_size-2]) >>> 14, (x * hann.hex[Hann_size-3]) >>> 13, (x * hann.hex[Hann_size-4]) >>> 12, (x * hann.hex[Hann_size-5]) >>> 11, (x * hann.hex[Hann_size-6]) >>> 10, (x * hann.hex[Hann_size-7]) >>> 9, (x * hann.hex[Hann_size-8]) >>> 8, (x * hann.hex[Hann_size-9]) >>> 7, (x * hann.hex[Hann_size-10]) >>> 6, (x * hann.hex[Hann_size-11]) >>> 5, (x * hann.hex[Hann_size-12]) >>> 4, (x * hann.hex[Hann_size-13]) >>> 3, (x * hann.hex[Hann_size-14]) >>> 2, (x * hann.hex[Hann_size-15]) >>> 1};
endmodule

// Módulo para la FFT
module FFT (
    input  wire [15:0] x,
    output reg [15:0] re,
    output reg [15:0] im
);
    assign {re, im} = fft #(256,16,-1,0)({x, ent_im});
endmodule

// Módulo para calcular la magnitud de los bins
module Magnitude (
    input  wire [15:0] re,
    input  wire [15:0] im,
    output reg [7:0] p
);
    assign p = $signed(re) * $signed(re) + $signed(im) * $signed(im);
endmodule

// Módulo para calcular la banda y el índice de E
module Banda (
    input  wire [7:0] k,
    output reg [3:0] L,
    output reg [3:0] bandas
);
    assign L = (k < 128) ? ($clog2(8 * k + 3)) : 255;
endmodule

// Módulo principal del espectrógrafo
module Spectrograma (
    input  wire [15:0] x,
    input  wire ent_val,
    output reg [7:0] bandas,
    output reg [3:0] E
);
    Hann hann_instance (.x(x), .hann(hann));
    FFT fft_instance (.x({x, ent_im}), .re(re), .im(im));
    Magnitude magnitude_instance (.re(re), .im(im), .p(p));
    Banda banda_instance (.k(k), .L(L), .bandas(bandas));

    reg [15:0] v;
    assign v = (x * hann.hann + 16'h8000) >>> 15;

    always @(posedge ent_val) begin
        if (ent_val == 1'b1) begin
            // FFT y cálculo de la magnitud
            fft_instance.fft_instance.v = v;
            fft_instance.fft_instance.ent_im = 0;
            magnitude_instance.magnitude_instance.re = re;
            magnitude_instance.magnitude_instance.im = im;

            // Cálculo de la banda
            for (int i = 0; i < 128; i++) begin
                if (i == k) begin
                    E <= {4{1'b1}};
                end else begin
                    L <= $clog2(8 * i + 3);
                end

                // Cálculo de la banda y el índice de E
                bandas_instance.banda_instance.k = i;
                bandas_instance.banda_instance.L = L;

                // Actualización de los valores
                if (i < k) begin
                    p <= re^2 + im^2;
                end else begin
                    p <= 0;
                end

                // Cálculo de la banda
                assign bandas = {bandas[3:0], Mitchell(k)};
            end
        end
    end
endmodule
