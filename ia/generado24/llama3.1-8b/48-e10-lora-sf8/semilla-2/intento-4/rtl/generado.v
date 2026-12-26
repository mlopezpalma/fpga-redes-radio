module lora_rx_sf8 (
  input clk,
  input rst,
  input signed [15:0] ent_val,
  input signed [15:0] ent_re,
  input signed [15:0] ent_im,
  output reg signed [7:0] sim[7:0],
  output reg signed [32:0] pico
);

// Módulo de generación de tabla del chirp
module lora_chirp (
  input clk,
  input rst,
  input signed [15:0] ent_val,
  output wire signed [15:0] chirp[255:0]
);
  integer i;
  reg [15:0] chirp_tmp;

  always @(posedge clk)
    if (rst)
      begin
        for (i = 0; i < 256; i++)
          chirp[i] <= 16'd0;
      end
    else
      begin
        for (i = 0; i < 256; i++)
          begin
            chirp_tmp = ent_val * sin((2.0 * M_PI * (i + 128) / 256));
            chirp[i] <= chirp_tmp;
          end
      end
endmodule

// Módulo de FFT de 256 puntos
module hdl_28a_fft (
  input clk,
  input rst,
  input signed [15:0] ent_re[255:0],
  input signed [15:0] ent_im[255:0],
  output reg signed [31:0] fft_re[255:0],
  output reg signed [31:0] fft_im[255:0]
);
  // Código implementado en el módulo hdl/28a-fft
endmodule

// Módulo de lora_rx con SF = 8 y FFT de 256 puntos
module lora_rx (
  input clk,
  input rst,
  input signed [15:0] ent_val,
  input signed [15:0] ent_re,
  input signed [15:0] ent_im,
  output reg signed [7:0] sim[7:0],
  output reg signed [32:0] pico
);
  wire signed [31:0] fft_re[255:0];
  wire signed [31:0] fft_im[255:0];

  lora_chirp chirp (
    .clk(clk),
    .rst(rst),
    .ent_val(ent_val),
    .chirp(chirp)
  );

  hdl_28a_fft fft (
    .clk(clk),
    .rst(rst),
    .ent_re(chirp),
    .ent_im({32'd0, chirp}),
    .fft_re(fft_re),
    .fft_im(fft_im)
  );

  reg [7:0] sim_tmp;
  integer i;

  always @(posedge clk)
    if (rst)
      begin
        for (i = 0; i < 8; i++)
          sim[i] <= 8'd0;
        pico <= 32'd0;
      end
    else
      begin
        // Buscar el bin ganador en la FFT
        integer max_bin;
        signed [31:0] max_pico;

        for (i = 0; i < 256; i++)
          if ((fft_re[i]^2 + fft_im[i]^2) > max_pico)
            begin
              max_bin <= i;
              max_pico <= fft_re[i]^2 + fft_im[i]^2;
            end

        // Generar el símbolo y calcular la potencia del bin ganador
        sim_tmp = 8'd0;
        for (i = 0; i < 8; i++)
          begin
            integer bin_idx = max_bin + 128 - (8 * i);
            if (bin_idx >= 0 && bin_idx < 256)
              sim_tmp[7-i] <= fft_re[bin_idx];
          end

        sim <= sim_tmp;
        pico <= max_pico;

      end
endmodule

// Módulo de lora_rx_sf8
module lora_rx_sf8 (
  input clk,
  input rst,
  input signed [15:0] ent_val,
  input signed [15:0] ent_re,
  input signed [15:0] ent_im,
  output reg signed [7:0] sim[7:0],
  output reg signed [32:0] pico
);
  lora_rx rx (
    .clk(clk),
    .rst(rst),
    .ent_val(ent_val),
    .ent_re(ent_re),
    .ent_im(ent_im),
    .sim(sim),
    .pico(pico)
  );
endmodule
