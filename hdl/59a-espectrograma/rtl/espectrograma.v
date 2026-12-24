// Espectrograma mel logarítmico en flujo (59a), bit a bit igual que modelo.py.
// Trama de 256 muestras sin solape: ventana de Hann, la FFT de 28a (N = 256),
// p = re² + im² de los bins 0..127, suma por 16 bandas mel y log2 de Mitchell.
// Tablas: hann.hex y bandas.hex (las escribe modelo.py); giros: w*.hex de 28a.
module espectrograma (
  input  wire               clk,
  input  wire               rst,
  input  wire               ent_val,   // hay muestra (p. ej. 12 kHz)
  input  wire signed [15:0] ent_x,
  output reg                sal_val,   // un ciclo por banda
  output reg                sal_ini,   // primera banda de una trama
  output reg         [3:0]  sal_b,     // banda
  output reg         [7:0]  sal_l      // energía: 8·log2 de Mitchell
);
  // ---- etapa 1: índice de la muestra y lectura de la ventana (ROM)
  reg  [16:0] hann [0:255];
  reg  [6:0]  bandas [0:127];          // {dentro, primero, ultimo, banda}
  initial begin
    $readmemh("hann.hex", hann);
    $readmemh("bandas.hex", bandas);
  end
  reg         [7:0]  n;
  reg         [16:0] h1;
  reg  signed [15:0] x1;
  reg                v1;
  always @(posedge clk) begin
    if (rst) n <= 8'd0;
    else if (ent_val) n <= n + 1'b1;
    h1 <= hann[n];
    x1 <= ent_x;
    v1 <= ent_val && !rst;
  end

  // ---- etapas 2 y 3: producto por la ventana (un DSP) y redondeo
  reg  signed [33:0] pv;
  reg                v2;
  reg  signed [15:0] xv;
  reg                v3;
  always @(posedge clk) begin
    pv <= x1 * $signed({1'b0, h1});
    v2 <= v1 && !rst;
    xv <= (pv + 34'sd16384) >>> 15;    // |x·h| ≤ 2^15·|x|: cabe en 16 bits
    v3 <= v2 && !rst;
  end

  // ---- la FFT de 28a: avanza con cada muestra enventanada
  wire               f_val, f_ini;
  wire        [7:0]  f_k;
  wire signed [15:0] f_re, f_im;
  fft #(.N(256), .W(16), .ESCALA(-1), .INVERSA(0)) u_fft (
    .clk(clk), .rst(rst), .ent_val(v3), .ent_re(xv), .ent_im(16'sd0),
    .sal_val(f_val), .sal_ini(f_ini), .sal_k(f_k), .sal_re(f_re), .sal_im(f_im));

  // ---- etapa 4: cuadrados (dos DSP) y lectura de la tabla de bandas
  reg  [30:0] cr, ci;                  // re² y im² ≤ 2^30
  reg  [6:0]  tb4;
  reg         v4;
  always @(posedge clk) begin
    cr  <= f_re * f_re;
    ci  <= f_im * f_im;
    tb4 <= bandas[f_k[6:0]];
    v4  <= f_val && !f_k[7] && !rst;   // solo la mitad k < 128
  end

  // ---- etapa 5: potencia del bin
  reg  [31:0] p5;
  reg  [6:0]  tb5;
  reg         v5;
  always @(posedge clk) begin
    p5  <= cr + ci;
    tb5 <= tb4;
    v5  <= v4 && tb4[6] && !rst;       // el bin pertenece a una banda
  end

  // ---- etapa 6: acumulador de la banda (36 bits: 18 bins de hasta 2^31)
  reg  [35:0] e6;
  reg  [3:0]  b6;
  reg         fin6;
  always @(posedge clk) begin
    if (v5) e6 <= (tb5[5] ? 36'd0 : e6) + p5;
    b6   <= tb5[3:0];
    fin6 <= v5 && tb5[4] && !rst;      // último bin: banda completa
  end

  // ---- etapa 7: log2 de Mitchell en octavos, saturado a 255
  function [7:0] log2m(input [35:0] v);
    integer i;
    reg [5:0]  k;
    reg [35:0] nv;
    reg [8:0]  l;
    begin
      k = 0;
      for (i = 1; i < 36; i = i + 1)
        if (v[i]) k = i;
      nv = v << (35 - k);              // el 1 alto, arriba del todo
      l = {k, nv[34 -: 3]};
      log2m = (v == 36'd0) ? 8'd0 : (l > 9'd255) ? 8'd255 : l[7:0];
    end
  endfunction
  always @(posedge clk) begin
    sal_val <= fin6 && !rst;
    sal_ini <= fin6 && (b6 == 4'd0);
    sal_b   <= b6;
    sal_l   <= log2m(e6);
  end
endmodule
