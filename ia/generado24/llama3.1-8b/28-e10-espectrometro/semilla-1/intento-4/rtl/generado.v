module fft #(
    parameter N = 64
) (
    input  wire clk,
    input  wire rst,

    input  wire [15:0] xr, // Real de la trama actual
    input  wire [15:0] xi, // Imaginario de la trama actual

    output reg [(N*16-1):0] Xr, // Real del resultado FFT
    output reg [(N*16-1):0] Xi   // Imaginario del resultado FFT
);

// Implementación del algoritmo FFT (simplificada)
always @(posedge clk) begin
    if (rst)
        Xr <= 0;
    else
        Xr <= xr;

    if (rst)
        Xi <= 0;
    else
        Xi <= xi;
end

endmodule

module espectrometro #(
    parameter N = 64,
    parameter W = 16,
    parameter L = 2
) (
    input  wire clk,
    input  wire rst,
    input  wire [W-1:0] ent_val, // Valor de la trama actual
    input  wire [W-1:0] ent_re,  // Real de la trama actual
    input  wire [W-1:0] ent_im,  // Imaginario de la trama actual

    output reg [(2*W + L - 1):0] sal_pot, // Potencia acumulada (suma de 2^L tramas)
    output wire [log2(N)-1:0] sal_k,      // Índice k del espectro
    output reg [N-1:0] sal_val[N],        // Valor del espectro en cada índice

    output reg [(W+7):0] saca_espectro  // Espectro acumulado (orden natural de k)
);

// RAM para almacenar la potencia acumulada
reg [2*W + L - 1:0] ram_pot[N];

initial begin
    // Inicializa la RAM con ceros
    for (int i = 0; i < N; i++)
        ram_pot[i] = 0;
end

// Instancia del módulo FFT
fft fft_inst (
    .clk(clk),
    .rst(rst),

    .xr(ent_re),
    .xi(ent_im),

    .Xr(Xr),
    .Xi(Xi)
);

always @(posedge clk) begin
    if (rst)
        sal_pot <= 0;
    else
        // Actualiza la potencia acumulada cada 2^L tramas
        if ((ent_val & (1 << L)) == 0) begin
            for (int i = 0; i < N; i++)
                ram_pot[i] += {Xr[(i*16)+15], Xr[(i*16)+14], Xr[(i*16)+13], Xr[(i*16)+12],
                                Xr[(i*16)+11], Xr[(i*16)+10], Xr[(i*16)+9],  Xr[(i*16)+8],
                                Xr[(i*16)+7],  Xr[(i*16)+6],  Xr[(i*16)+5],  Xr[(i*16)+4],
                                Xr[(i*16)+3],  Xr[(i*16)+2],  Xr[(i*16)+1],  Xr[(i*16)],
                                Xi[(i*16)+15],Xi[(i*16)+14],Xi[(i*16)+13],Xi[(i*16)+12],
                                Xi[(i*16)+11],Xi[(i*16)+10],Xi[(i*16)+9],  Xi[(i*16)+8],
                                Xi[(i*16)+7],  Xi[(i*16)+6],  Xi[(i*16)+5],  Xi[(i*16)+4],
                                Xi[(i*16)+3],  Xi[(i*16)+2],  Xi[(i*16)+1],  Xi[(i*16)]};
            sal_k <= ent_val;
            sal_pot <= ram_pot[ent_val];
        end

    // Calcula el espectro acumulado cada 2^L tramas
    if ((ent_val & (1 << L)) == 0) begin
        for (int i = 0; i < N; i++)
            sal_val[i] <= {Xr[(i*16)+15], Xr[(i*16)+14], Xr[(i*16)+13], Xr[(i*16)+12],
                            Xr[(i*16)+11], Xr[(i*16)+10], Xr[(i*16)+9],  Xr[(i*16)+8],
                            Xr[(i*16)+7],  Xr[(i*16)+6],  Xr[(i*16)+5],  Xr[(i*16)+4],
                            Xr[(i*16)+3],  Xr[(i*16)+2],  Xr[(i*16)+1],  Xr[(i*16)],
                            Xi[(i*16)+15],Xi[(i*16)+14],Xi[(i*16)+13],Xi[(i*16)+12],
                            Xi[(i*16)+11],Xi[(i*16)+10],Xi[(i*16)+9],  Xi[(i*16)+8],
                            Xi[(i*16)+7],  Xi[(i*16)+6],  Xi[(i*16)+5],  Xi[(i*16)+4],
                            Xi[(i*16)+3],  Xi[(i*16)+2],  Xi[(i*16)+1],  Xi[(i*16)]};
        saca_espectro <= $signed(sal_pot);
    end
end

endmodule
