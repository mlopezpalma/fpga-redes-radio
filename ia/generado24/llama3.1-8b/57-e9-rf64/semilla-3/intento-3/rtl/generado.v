// mlp_hls4ml.sv: implementación de la red neuronal MLP con HLS4ML
module mlp_hls4ml (
    input  wire clk,
    input  wire rst_n, // reset activo a nivel bajo
    input  [319:0] x,   // píxeles 64x5 bits
    input  wire x_valid, // señal de inicio (ap_start)
    output reg z_listo, // salida de la red (ap_ready)
    output reg [10*BZ-1:0] z, // logit con signo (el k en z[BZ*k +: BZ])
    output reg z_valid  // señal de fin (ap_vld)
);

// parámetros de diseño
parameter BZ = 21; // bits por bloque

// variables internas
reg [63:0] a1; // acumulador para la función ReLU
reg [63:0] h;  // salida de la función ReLU (bloques)

reg [31:0] W1, b1, W2, b2; // pesos y biases en enteros

// señales de reloj
reg signed [31:0] a1_signed;
reg signed [31:0] h_signed;

// sincronizador para la salida de la red
reg z_listo_reg, z_valid_reg;

always @(posedge clk) begin
    if (rst_n == 0) begin
        // reset al nivel bajo
        z_listo <= 1'b0;
        z_valid <= 1'b0;
        z <= 'd0;
    end else begin
        // procesamiento de la entrada
        if (x_valid == 1'b1) begin
            // cargamos los pesos y biases en enteros
            W1 <= {32'h00000000, carga.W1};
            b1 <= {32'h00000000, carga.b1};
            W2 <= {32'h00000000, carga.W2};
            b2 <= {32'h00000000, carga.b2};

            // procesamiento de la entrada
            a1_signed <= x[63:0] << 16;
            for (int i = 0; i < N0/BZ; i++) begin
                h[i*BZ +: BZ] <= (a1_signed >> i) & ((1 << BZ) - 1);
            end

            // salida de la red
            z_listo_reg <= 1'b1;
            z_valid_reg <= 1'b1;

        end else begin
            // no hay entrada válida
            z_listo_reg <= 1'b0;
            z_valid_reg <= 1'b0;
        end

    end
end

// sincronizador para la salida de la red
always @(posedge clk) begin
    if (rst_n == 0) begin
        // reset al nivel bajo
        z_listo <= 1'b0;
        z_valid <= 1'b0;
    end else begin
        // salida de la red
        z_listo <= z_listo_reg;
        z_valid <= z_valid_reg;
    end
end

// función ReLU
function reg [63:0] relu (reg [63:0] a);
    return (a >> 16) & ((1 << 16) - 1);
endfunction

// salida de la red
always @(posedge clk) begin
    if (rst_n == 0) begin
        // reset al nivel bajo
        z <= 'd0;
    end else begin
        // salida de la red
        for (int i = 0; i < N2/BZ; i++) begin
            z[i*BZ +: BZ] <= W2[BZ*i+:BZ] * h[i+BZ-1:BZ+i] + (b2 << 16);
        end
    end
end

// señal de fin (ap_vld)
always @(posedge clk) begin
    if (rst_n == 0) begin
        // reset al nivel bajo
        z_valid <= 1'b0;
    end else begin
        // salida de la red
        z_valid <= z_listo_reg;
    end
end

// carga de los pesos y biases en enteros
function reg [31:0] carga (reg [31:0] W1, reg [31:0] b1);
    return {W1[15:0], 16'h0000};
endfunction

parameter N0 = 64; // número de píxeles en la capa de entrada
parameter N1 = 16; // número de unidades ocultas
parameter N2 = 10; // número de unidades en la capa de salida

// sincronizador para la señal de inicio (ap_start)
reg x_valid_reg;
always @(posedge clk) begin
    if (rst_n == 0) begin
        // reset al nivel bajo
        x_valid_reg <= 1'b0;
    end else begin
        // salida de la red
        x_valid_reg <= ~x_valid; // señal de inicio activa a cada píxeles
    end
end

// salida de la red
always @(posedge clk) begin
    if (rst_n == 0) begin
        // reset al nivel bajo
        z_listo <= 1'b0;
        x_valid <= 1'b0;
    end else begin
        // salida de la red
        z_listo <= z_listo_reg;
        x_valid <= x_valid_reg;
    end
end

// función ReLU
function reg [63:0] relu (reg [63:0] a);
    return (a >> 16) & ((1 << 16) - 1);
endfunction

endmodule
