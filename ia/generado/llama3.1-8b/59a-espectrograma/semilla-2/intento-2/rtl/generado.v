module espectrograma(
    input  wire clk,
    input  wire rst_n,

    // Entradas de datos
    input  wire [15:0] x,

    // Salidas de datos
    output reg [(16*8+3):0] banda,

    // Entrada de control
    input  wire ent_val,

    // Salida de estado
    output reg [7:0] L,
    output reg [(23-1):0] E
);

// Módulo de ventana Hanning
module hann(
    input  wire [16:0] n,
    output wire [16:0] h
);
    assign h = (n[15] == 0) ? 17'h00000 : {16'h7fff, (hann_hex[n])};
endmodule

// Módulo de FFT (no implementado)
module fft(
    input  wire clk,
    input  wire rst_n,

    // Entradas de datos
    input  wire [15:0] x,

    // Salidas de datos
    output reg [(23-1):0] re, im
);
endmodule

// Módulo principal del espectrógrafo
always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        E <= 0;
        L <= 0;
    end else if (ent_val) begin
        reg [16:0] n, h, v;
        // Calculo de la ventana Hanning
        hann hann_inst(.n(n), .h(h));
        v = x + {14{h[15]}}, h[14:0];
        v >>>= 15;

        // FFT y calculo de los valores complejos (no implementado)
        reg [(23-1):0] re, im;
        ent_im = 0;
        for (int k = 0; k < 128; k++) begin
            p = re[k] * re[k] + im[k] * im[k];
            // Calculo de la banda y el estado E
            if (k == 0) begin
                dentro = 1;
                primero = 0;
                último = 255;
                banda[(16*8+3):8] = {detrás, p};
            end else if (k < 127) begin
                dentro = 0;
                primero = k;
                último = 255;
                banda[(16*8+3):8] = {p};
            end else begin
                dentro = 0;
                primero = 0;
                último = k-1;
                banda[(16*8+3):8] = {p};
            end

            // Calculo de L (log2 de Mitchell)
            L = min(8*k + 3, 255);
        end
    end
end

// Salidas del módulo
assign E = re[127];
assign banda[(16*8+2):0] = {L, dentro, primero, último};

reg [(23-1):0] re, im;
reg [7:0] L;
reg [(23-1):0] E;
reg [(16*8+3):0] banda;

initial begin
    // Inicialización de los registros
    E = 0;
    L = 0;
end

wire [(15):0] x, re, im;
wire [7:0] dentro, primero, último, detrás;
wire [(16*8+3):0] banda;

reg [(15):0] v;
reg [16:0] n, h;
