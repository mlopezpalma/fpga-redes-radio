module lora_rx_sf8(
    input clk,
    input rst,
    input [15:0] ent_val,
    input [15:0] ent_re,
    input [15:0] ent_im,
    output reg [7:0] sim[256],
    output reg [31:0] pico
);

// Generación de la tabla del chirp con M = 256
reg [15:0] chirp_tab [255:0];
initial begin
    for (int i = 0; i < 256; i++) begin
        chirp_tab[i] = $signext(16'h0000) + $csc($cos(2 * M_PI * i / 256), $sin(2 * M_PI * i / 256));
    end
end

// Giros de la FFT de 256 puntos
reg [15:0] fft_tab [255:0];
initial begin
    for (int i = 0; i < 256; i++) begin
        fft_tab[i] = $signext(16'h0000) + $csc($cos(2 * M_PI * i / 256), $sin(2 * M_PI * i / 256));
    end
end

// Instancia del módulo lora_rx con SF = 8 y FFT de 256 puntos
lora_rx #(
    .SF(8),
    .FFT_SIZE(256)
) lora_rx_inst (
    .clk(clk),
    .rst(rst),
    .ent_val(ent_val),
    .ent_re(ent_re),
    .ent_im(ent_im),
    .sim(sim),
    .pico(pico)
);

// Instancia del módulo hdl/28a-fft con FFT de 256 puntos
hdl_28a_fft #(
    .FFT_SIZE(256)
) fft_inst (
    .clk(clk),
    .rst(rst),
    .ent_val(ent_val),
    .ent_re(ent_re),
    .ent_im(ent_im),
    .sim(sim),
    .fft_tab(fft_tab)
);

// Instancia del módulo hdl/48b-lora con SF = 8 y FFT de 256 puntos
hdl_48b_lora #(
    .SF(8),
    .FFT_SIZE(256)
) lora_inst (
    .clk(clk),
    .rst(rst),
    .ent_val(ent_val),
    .ent_re(ent_re),
    .ent_im(ent_im),
    .sim(sim),
    .pico(pico),
    .chirp_tab(chirp_tab)
);

endmodule
