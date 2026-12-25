module mlp_hls4ml (
    input  wire        clk,
    input  wire        rst_n, // Sincrono y activo a nivel bajo
    input  wire [319:0] x,     // Píxeles de 5 bits (64 píxeles)
    input  wire         x_valido, // Ap_start
    output reg          x_listo, // Ap_ready
    output wire [10*BZ-1:0] z,   // Logits con signo
    output wire         z_valido // Ap_vld
);

// Definición de las constantes y los desplazamientos
parameter BZ = 21; // Bits por logit (21)
parameter W   = 8; // Bits de los pesos

reg [BZ-1:0] a1[BZ-1:0]; // Acumuladores para la capa oculta
reg [W-1:0]  w1[N2*BZ-1:0], b1[BZ-1:0];
reg [W-1:0]  w2[N1-1:0], b2[BZ-1:0];

// Definición de las constantes
parameter N0 = 64;
parameter N1 = 16;
parameter N2 = 10;

wire [31:0] peso;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Reset sincrono
        w1 <= 'b0;
        b1 <= 'b0;
        w2 <= 'b0;
        b2 <= 'b0;
    end else if (x_valido == 1'b1) begin
        peso = $readmemh("pesos.json", 32'h00000000); // Leemos el primer peso
        w1[N2*BZ-1:N2*BZ] = peso[7:0];
        b1[BZ-1:BZ] = peso[15:8];
    end
end

// Calculo de la capa oculta (ReLU)
always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Reset sincrono
        a1 <= 'b0;
    end else if (x_valido == 1'b1) begin
        for (int i = BZ-1; i >= 0; i--) begin
            integer j;
            for (j = N0-1; j >= 0; j--) begin
                a1[i] <= a1[i] + w1[N2*BZ+i+BZ-1:N2*BZ+i] * x[5*BZ+j+3:5*BZ+j];
            end
        end

        // Aplicar ReLU
        for (int i = BZ-1; i >= 0; i--) begin
            a1[i] <= $signed(a1[i]) >> W;
            if (a1[i][BZ-1] == 1'b1) begin
                a1[i][BZ-1:0] <= {{(BZ-1){1'b0}}, 1'b0};
            end else begin
                a1[i][BZ-1:0] <= $signed(a1[i]) >> W;
            end
        end
    end
end

// Calculo de los logits (capa de salida)
always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Reset sincrono
        z <= 'b0;
    end else if (x_valido == 1'b1) begin
        for (int i = N1-1; i >= 0; i--) begin
            integer j;
            for (j = BZ-1; j >= 0; j--) begin
                z[BZ*i+j] <= w2[i*BZ+BZ-1:i*BZ] * a1[j];
            end

            // Sumar los pesos de la capa de salida
            for (j = BZ-1; j >= 0; j--) begin
                z[BZ*i+j] <= z[BZ*i+j] + b2[BZ*j+BZ-1:BZ*j];
            end
        end

        // Aplicar softmax no requerido en esta implementación
    end
end

// Señal de salida para indicar que el proceso de cómputo ha terminado
assign x_listo = (x_valido == 1'b0);

endmodule
