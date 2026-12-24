module espectrograma (
    input clk,
    input rst_n,
    input ent_val,
    output reg [255:0] E,
    output reg [(8*23-1):0] L
);

// Módulo de trama con Hann
reg [15:0] x;
reg [16:0] hann;

initial begin
    $readmemh("hann.hex", hann);
end

always @(posedge clk) begin
    if (rst_n == 1'b0) begin
        E <= 'b0;
        L <= 'b0;
    end else if (ent_val == 1'b1) begin
        // Avanzar la trama y calcular el valor de x
        x <= {x[15:0], 16'h0000};
        for (int i = 0; i < 256; i++) begin
            if (i == n) begin
                x[i] <= {{(hann[n] & 16'b1111), 11'b0}} >> 4;
            end else begin
                x[i] <= 16'h0000;
            end
        end

        // Calcular el valor de E
        E <= (x * hann[n] + 2^14) >>> 15;

        // Actualizar n
        n <= n + 1;
    end
end

// Módulo de FFT
wire [23:0] re, im;
reg [(8*23-1):0] bandas;

integer k;

always @(posedge clk) begin
    if (rst_n == 1'b0) begin
        E <= 'b0;
        L <= 'b0;
        n <= 0;
    end else if (ent_val == 1'b1) begin
        // Realizar FFT
        fft #(256,16,-1,0) uut (
            .clk(clk),
            .rst_n(rst_n),
            .x(x),
            .re(re),
            .im(im)
        );

        // Calcular la potencia de cada banda
        for (int k = 0; k < 128; k++) begin
            p <= re[k]^2 + im[k]^2;

            // Calcula el rango de bits para L
            L <= min(8*k + 3, 255);

            // Calcula la banda actual
            if (k == 0) begin
                dentro <= re[0];
                primero <= re[0];
                último <= im[127];
                banda <= {re[0], im[127]};
            end else if (k < 128-1) begin
                dentro <= re[k];
                primero <= re[k];
                últimob <= im[127-k];
                banda <= {re[k], im[127-k]};
            end else begin
                dentro <= re[k];
                primero <= re[k];
                último <= im[0];
                banda <= {re[k], im[0]};
            end

            // Actualizar E y L
            if (E != 'b0) begin
                E <= 0;
            end
        end
    end
end

// Módulo de log2
reg [(8*23-1):0] Mitchell;

always @(posedge clk) begin
    if (rst_n == 1'b0) begin
        E <= 'b0;
        L <= 'b0;
        n <= 0;
    end else if (ent_val == 1'b1) begin
        // Calcular log2 de Mitchell
        for (int i = 0; i < 256; i++) begin
            Mitchell[i] <= $clog2(i+1);
        end

        // Actualizar L
        L <= min(Mitchell[k], 255);
    end
end

// Entradas y salidas del módulo
reg [15:0] n;

endmodule
