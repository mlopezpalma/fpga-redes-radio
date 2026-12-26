// Módulo fft_etapa: una etapa de la transformada rápida de Fourier (FFT)
module fft_etapa(
  input  wire clk,
  input  wire rst_n,

  // Entradas
  input  [15:0] re_in,   // Real parte de la entrada
  input  [15:0] im_in,   // Imaginaria parte de la entrada

  // Salidas
  output reg [15:0] re_out,  // Real parte de la salida
  output reg [15:0] im_out    // Imaginaria parte de la salida
);

  // Parámetros
  parameter N = 64;       // Tamaño del FFT

  // Variables internas
  reg [15:0] ur, ui, wr;
  reg [15:0] wi;

  always @(posedge clk) begin
    if (!rst_n) begin
      re_out <= 16'd0;
      im_out <= 16'd0;
    end else begin
      // Etapa de la FFT: multiplicación por una constante angular
      ur <= re_in;
      ui <= im_in;

      wr <= {1'b0, re_in[15], re_in[14:6]};
      wi <= {1'b0, im_in[15], im_in[14:6]};

      // Tres multiplicaciones en lugar de cuatro
      reg [15:0] k1, k2, k3;
      k1 = wr * (ur + ui);
      k2 = ur * (wi - wr);
      k3 = ui * (wr + wi);

      re_out <= k1 - k3;
      im_out <= k1 + k2;
    end
  end

endmodule // fft_etapa

// Módulo fft64: FFT de tamaño 64
module fft64(
  input  wire clk,
  input  wire rst_n,

  // Entradas
  input  [15:0] re_in,   // Real parte de la entrada
  input  [15:0] im_in    // Imaginaria parte de la entrada

  // Salidas
  output reg [15:0] re_out,  // Real parte de la salida
  output reg [15:0] im_out   // Imaginaria parte de la salida
);

  // Parámetros
  parameter N = 64;       // Tamaño del FFT

  // Módulo fft_etapa
  fft_etapa etapa(
    .clk(clk),
    .rst_n(rst_n),

    // Entradas
    .re_in(re_in),
    .im_in(im_in),

    // Salidas
    .re_out(re_out),
    .im_out(im_out)
  );

endmodule // fft64
