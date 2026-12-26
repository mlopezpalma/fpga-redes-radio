module quita_cp(
    input clk,
    input rst,
    input [15:0] ent_val,
    input [15:0] ent_re,
    input [15:0] ent_im,

    output reg [15:0] sal_val,
    output reg [5:0] sal_k,
    output reg [15:0] sal_re,
    output reg [15:0] sal_im
);

// Constantes
localparam N = 64;
localparam CP = 16;

// Registros para almacenar los datos de cada símbolo
reg [N*2-1:0] re_símbolo;
reg [N*2-1:0] im_símbolo;

// Contador de muestras válidas por símbolo
reg [7:0] contador_símbolos;

initial begin
    contador_símbolos <= 0;
end

always @(posedge clk) begin
    if (rst)
        contador_símbolos <= 0;
    else begin
        // Contador de muestras válidas por símbolo
        if (ent_val != 16'h0000)
            contador_símbolos <= contador_símbolos + 1;

        // Almacenar datos de cada símbolo
        if (contador_símbolos == N) begin
            re_símbolo <= {ent_re, ent_im};
            im_símbolo <= {ent_im, -ent_re}; // para FFT conjugada
            contador_símbolos <= 0;
        end
    end
end

// Descartar prefijo cíclico y pasar a FFT
always @(posedge clk) begin
    if (contador_símbolos < N-1)
        sal_val <= 16'h0000;
    else begin
        // Descartar prefijo cíclico
        re_símbolo <= {re_símbolo[N*2-1-N:CP], re_símbolo[CP-1:0]};
        im_símbolo <= {im_símbolo[N*2-1-N:CP], im_símbolo[CP-1:0]};

        // Pasar a FFT
        sal_val <= 16'h0000;
        sal_k <= 6'b000000; // inicializado en cero
        sal_re <= 16'h0000;
        sal_im <= 16'h0000;

        fft64 re_fft, im_fft;
        assign re_fft.re = re_símbolo[N*2-1:CP];
        assign re_fft.im = im_símbolo[N*2-1:CP];

        // Llamar a la FFT de 28a
        begin
            re_fft.fft();
        end

        sal_re <= re_fft.sal_re;
        sal_im <= re_fft.sal_im;

        // Obtener los datos QPSK del símbolo
        for (int i = 0; i < N/2; i++) begin
            if ((sal_re[i*16] < 0) && (sal_im[i*16] >= 0)) sal_k[i*6+5] <= 1'b1;
            else if ((sal_re[i*16] >= 0) && (sal_im[i*16] < 0)) sal_k[i*6+5] <= 1'b0;

            if ((sal_re[i*16] < 0) && (sal_im[i*16] < 0)) sal_k[i*6+4] <= 1'b1;
            else if ((sal_re[i*16] >= 0) && (sal_im[i*16] >= 0)) sal_k[i*6+4] <= 1'b0;

            if ((sal_re[i*16] < 0) && (sal_im[i*16] > 0)) sal_k[i*6+3] <= 1'b1;
            else if ((sal_re[i*16] >= 0) && (sal_im[i*16] < 0)) sal_k[i*6+3] <= 1'b0;

            if ((sal_re[i*16] > 0) && (sal_im[i*16] < 0)) sal_k[i*6+2] <= 1'b1;
            else if ((sal_re[i*16] < 0) && (sal_im[i*16] >= 0)) sal_k[i*6+2] <= 1'b0;

            if ((sal_re[i*16] > 0) && (sal_im[i*16] > 0)) sal_k[i*6+1] <= 1'b1;
            else if ((sal_re[i*16] < 0) && (sal_im[i*16] < 0)) sal_k[i*6+1] <= 1'b0;

            if ((sal_re[i*16] > 0) && (sal_im[i*16] < 0)) sal_k[i*6+0] <= 1'b1;
            else if ((sal_re[i*16] < 0) && (sal_im[i*16] > 0)) sal_k[i*6+0] <= 1'b0;

        end
    end
end

endmodule
