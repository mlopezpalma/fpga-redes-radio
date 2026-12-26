module espectrometro #(parameter N = 64, W = 16, L = 2)(
    input clk,
    input rst,
    input [(W - 1):0] ent_val,
    input [(W - 1):0] ent_re,
    input [(W - 1):0] ent_im,

    output reg [(W * 2 + L - 1):0] sal_pot,
    output [7:0] sal_k,

    output [(W - 1):0] sal_val
);

wire signed [(W - 1):0] re, im;
reg signed [(W - 1):0] xr;

// Instancia la FFT de 28a
fft fft_inst(
    .clk(clk),
    .rst(rst),
    .ent_re(ent_re),
    .ent_im(ent_im),
    .sal_k(sal_k[7:0]), // Cambio aquí
    .sal_xr(xr)
);

// Calcula |X[k]|² = re² + im² de cada salida
reg signed [(W - 1):0] xre, xi;

assign xre = xr * xr;
assign xi = im * im; // Cambio aquí

// Suma de 2^L tramas en una RAM de N palabras
reg [N-1:0] ram[N-1:0];
reg [$clog2(N)-1:0] cont;

always @(posedge clk)
begin
    if (rst)
        cont <= 0;
    else
        cont <= cont + 1;
end

always @(posedge clk)
begin
    if (cont == ((N > 1) ? $clog2(N) - 1 : N-1))
    begin
        ram[0] <= xre + xi;
        for (int i = 1; i < N; i++)
            ram[i] <= ram[i-1] + xre + xi;
        cont <= 0;
    end
end

// Sacar el espectro acumulado cada 2^L tramas
reg [(W * 2 + L - 1):0] sal_pot_reg;
always @(posedge clk)
begin
    if (cont == ((N > 1) ? $clog2(N) - 1 : N-1))
        sal_pot_reg <= ram[N-1];
end

// Puertos de salida
assign sal_val = xr[0];
assign sal_pot = sal_pot_reg;

endmodule
