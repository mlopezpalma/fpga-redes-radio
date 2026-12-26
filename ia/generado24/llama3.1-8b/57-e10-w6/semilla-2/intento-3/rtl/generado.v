module mlp_hls4ml (
    input clk,
    input rst,
    input [319:0] x,
    input x_valido,
    output reg x_listo,
    output reg z[47:0],
    output reg z_valido
);

// Definición de los acumuladores
reg [17-1:0] a1;
reg [6-1:0] w1, b1;
reg [18-1:0] h;
reg [6-1:0] w2, b2;

// Definición del modelo
parameter W = 6;
parameter BZ = 2*W + 5;
parameter TIME_UNIT = 1ns; // Agregar unidad de tiempo

always @(posedge clk) begin
    if (rst) begin
        a1 <= 'b0;
        h <= 'b0;
        z <= 'b0;
        x_listo <= 0;
        z_valido <= 0;
    end else if (x_valido) begin
        // Lectura de los pesos
        w1 <= {w1[5:0], 8'h0};
        b1 <= {b1[5:0], 8'h0};
        w2 <= {w2[5:0], 8'h0};
        b2 <= {b2[5:0], 8'h0};

        // Inicialización de los acumuladores
        a1 <= 'b0;
        h <= 'b0;

        // Cálculo del primer acumulador
        for (int i = 0; i < 16; i++) begin
            a1[5*i+4] <= w1[5*i+4] * x[5*i+4] + b1[5*i+4];
        end

        // Aplicación de la ReLU al primer acumulador
        for (int i = 0; i < 16; i++) begin
            if (a1[5*i+4] >> W > 0) h[i] <= a1[5*i+4] >> W;
        end

        // Cálculo del segundo acumulador
        for (int j = 0; j < 10; j++) begin
            z[j*BZ+j] <= w2[5*j+4] * h[5*j+4] + b2[5*j+4];
        end

        // Verificación de la salida
        if (z_valido) x_listo <= 1;
    end
end

// Implementación del modelo en Verilog
assign z = {h, z};
assign z_valido = |z;

endmodule
