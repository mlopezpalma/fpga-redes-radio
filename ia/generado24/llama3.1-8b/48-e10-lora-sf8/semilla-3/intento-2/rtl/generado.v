module lora_rx_sf8(
  input clk,
  input rst,
  input [15:0] ent_val,
  input [15:0] ent_re,
  input [15:0] ent_im,
  output reg sim_val,
  output wire [7:0] sim,
  output wire [31:0] pico
);

// Importar módulos necesarios
import "DPI-C" function void lora_rx(
  input clk,
  input rst,
  input [15:0] ent_val,
  input [15:0] ent_re,
  input [15:0] ent_im,
  output reg sim_val,
  output wire [7:0] sim
);

import "DPI-C" function void fft_256(
  input clk,
  input rst,
  input [15:0] in_re,
  input [15:0] in_im,
  output wire [31:0] out_re,
  output wire [31:0] out_im
);

// Generar tabla del chirp con M = 256
reg [7:0] chirp_tab [255:0];
initial begin
  for (int i = 0; i < 256; i++) begin
    chirp_tab[i] = $clog2(i);
  end
end

// Generar giros de la FFT de 256
reg [7:0] fft_tab [255:0];
initial begin
  for (int i = 0; i < 256; i++) begin
    fft_tab[i] = $clog2(i);
  end
end

// Instanciar módulos lora_rx y fft_256
lora_rx rx(
  .clk(clk),
  .rst(rst),
  .ent_val(ent_val),
  .ent_re(ent_re),
  .ent_im(ent_im),
  .sim_val(sim_val),
  .sim(sim)
);

// Conectar tabla del chirp a lora_rx
always @(posedge clk) begin
  if (rst) begin
    sim_val <= 1'b0;
    sim <= 8'd0;
  end else begin
    for (int i = 0; i < 256; i++) begin
      if (chirp_tab[i] == fft_tab[rx.sim_val]) begin
        sim <= i;
      end
    end
  end
end

// Conectar giros de la FFT a lora_rx
always @(posedge clk) begin
  if (rst) begin
    pico <= 32'd0;
  end else begin
    pico <= rx.pico | fft_256.clk | fft_256.rst | fft_256.in_re | fft_256.in_im | fft_256.out_re | fft_256.out_im;
  end
end

// Instanciar módulo fft_256
fft_256 fft(
  .clk(clk),
  .rst(rst),
  .in_re(16'd0), // No se utiliza en este ejemplo
  .in_im(16'd0), // No se utiliza en este ejemplo,
  .out_re(pico[31:0]),
  .out_im(pico[31:0])
);

endmodule
