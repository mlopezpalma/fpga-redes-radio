module fft_etapa(
  input  wire clk,
  input  wire rst_n,

  // Entradas
  input  [15:0] re_in,   // Real parte de la entrada
  input  [15:0] im_in    // Imaginaria parte de la entrada

  // Salidas
  output reg [15:0] re_out,  // Real parte de la salida
  output reg [15:0] im_out   // Imaginaria parte de la salida
);

  parameter N = 64;       // Tamaño del FFT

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
      reg [16:0] k1, k2, k3;
      k1 = wr * (ur + ui);
      k2 = ur * (wi - wr);
      k3 = ui * (wr + wi);

      re_out <= k1[15:0];
      im_out <= k1[15:0] + k2[15:0];
    end
  end

endmodule // fft_etapa

module fft64(
  input  wire clk,
  input  wire rst_n,

  // Entradas
  input  [15:0] re_in,   // Real parte de la entrada
  input  [15:0] im_in    // Imaginaria parte de la salida

  // Salidas
  output reg [15:0] re_out,  // Real parte de la salida
  output reg [15:0] im_out   // Imaginaria parte de la salida
);

  parameter N = 64;       // Tamaño del FFT

  wire clk_1, clk_2, rst_n_1, rst_n_2;
  assign clk_1 = clk;
  assign clk_2 = clk;
  assign rst_n_1 = rst_n;
  assign rst_n_2 = rst_n;

  fft_etapa etapa1(
    .clk(clk_1),
    .rst_n(rst_n_1),

    // Entradas
    .re_in(re_in),
    .im_in(im_in),

    // Salidas
    .re_out(re_out1),
    .im_out(im_out1)
  );

  fft_etapa etapa2(
    .clk(clk_2),
    .rst_n(rst_n_2),

    // Entradas
    .re_in(re_out1),
    .im_in(im_out1),

    // Salidas
    .re_out(re_out),
    .im_out(im_out)
  );

endmodule // fft64
