// Ejercicio 43.9: entrada del receptor OFDM. Cuenta 80 muestras por símbolo
// (alineadas desde el reset), descarta las 16 del prefijo y pasa las 64
// restantes a la FFT de 64 puntos de 28a (hdl/28a-fft/rtl/fft64.v).
module quita_cp (
    input  wire               clk,
    input  wire               rst,
    input  wire               ent_val,
    input  wire signed [15:0] ent_re,
    input  wire signed [15:0] ent_im,
    output wire               sal_val,   // un bin por ciclo, orden natural
    output wire [5:0]         sal_k,
    output wire signed [15:0] sal_re,    // Y_k / 64
    output wire signed [15:0] sal_im
);
    reg        v;
    reg [6:0]  c;                        // posición en el símbolo: 0…79
    reg signed [15:0] xr, xi;
    always @(posedge clk) begin
        xr <= ent_re;
        xi <= ent_im;
        v  <= ent_val & (c >= 7'd16);    // el prefijo no entra en la FFT
        if (ent_val) c <= (c == 7'd79) ? 7'd0 : c + 7'd1;
        if (rst) begin
            c <= 7'd0;
            v <= 1'b0;
        end
    end
    fft64 u_fft (.clk(clk), .rst(rst), .ent_val(v), .ent_re(xr), .ent_im(xi),
                 .sal_val(sal_val), .sal_ini(), .sal_k(sal_k), .sal_re(sal_re),
                 .sal_im(sal_im));
endmodule
