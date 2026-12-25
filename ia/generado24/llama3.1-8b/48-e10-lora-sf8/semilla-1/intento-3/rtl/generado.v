module lora_rx_sf8(
    input clk,
    input rst,
    input [15:0] ent_val,
    input [15:0] ent_re,
    input [15:0] ent_im,
    output reg [7:0] sim[256],
    output reg [31:0] pico
);

// Módulo lora_rx (envoltorio de lora con SF = 8 y FFT de 256 puntos)
module lora_rx(
    input clk,
    input rst,
    input [15:0] ent_val,
    input [15:0] ent_re,
    input [15:0] ent_im,
    output reg [7:0] sim[256]
);

    // Generación de la tabla del chirp con M = 256
    reg [15:0] chirp_tab [255:0];
    initial begin
        for (int i = 0; i < 256; i++) begin
            chirp_tab[i] = $signext(16'h0000) + $csc($cos(2 * M_PI * i / 256), $sin(2 * M_PI * i / 256));
        end
    end

endmodule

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
    .sim(sim)
);

// Módulo hdl_48b_lora (envoltorio de lora_rx)
module hdl_48b_lora(
    input clk,
    input rst,
    input [15:0] ent_val,
    input [15:0] ent_re,
    input [15:0] ent_im
);

    // Instancia del módulo lora_rx con SF = 8 y FFT de 256 puntos
    lora_rx #(
        .SF(8),
        .FFT_SIZE(256)
    ) lora_rx_inst (
        .clk(clk),
        .rst(rst),
        .ent_val(ent_val),
        .ent_re(ent_re),
        .ent_im(ent_im)
    );

endmodule

// Módulo hdl_48b_lora (envoltorio de lora_rx)
module hdl_28a_fft(
    input clk,
    input rst,
    input [15:0] ent_val,
    input [15:0] ent_re,
    input [15:0] ent_im
);

endmodule

// Instancia del módulo lora_rx_sf8
lora_rx_sf8 #(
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

endmodule
