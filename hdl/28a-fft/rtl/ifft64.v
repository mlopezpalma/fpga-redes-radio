// Envoltorio para el banco: FFT de 64 puntos inversa.
module ifft64 (
  input  wire              clk, rst, ent_val,
  input  wire signed [15:0] ent_re, ent_im,
  output wire              sal_val, sal_ini,
  output wire [5:0]        sal_k,
  output wire signed [15:0] sal_re, sal_im
);
  fft #(.N(64), .W(16), .ESCALA(-1), .INVERSA(1)) u (.clk(clk), .rst(rst),
    .ent_val(ent_val), .ent_re(ent_re), .ent_im(ent_im), .sal_val(sal_val),
    .sal_ini(sal_ini), .sal_k(sal_k), .sal_re(sal_re), .sal_im(sal_im));
endmodule
