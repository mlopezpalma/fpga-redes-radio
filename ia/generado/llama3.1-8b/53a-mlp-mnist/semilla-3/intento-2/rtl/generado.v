module mlp #(parameter N0 = 784, N1 = 32, N2 = 10, P = 8, WA = 32) (
    input  wire [63:0] ent_val,
    output reg [9:0] argmax,
    output reg [31:0] h_out
);

// Capa 1: Acumuladores y multiplicadores de pesos
reg [P-1:0] accum[P-1:0];
reg [WA-1:0] w[P-1:0];

initial begin
    // Cargar pesos desde archivo HEX
    for (int i = 0; i < P; i++) begin
        for (int j = 0; j < WA/8; j++) begin
            $readmemh("w1.hex", w[i][j*8+:8]);
        end
    end
end

always @(ent_val) begin
    // Capa 1: Acumuladores y multiplicadores de pesos
    for (int i = 0; i < N0/P; i++) begin
        for (int j = 0; j < P; j++) begin
            accum[j] <= ent_val[i*P+j];
        end
    end

    // Ajustar sesgo y normalizar a [0,255]
    for (int i = 0; i < N1/P; i++) begin
        h_out[i] <= {{WA{ent_val[i*N1/P]}}, {WA{ent_val[(i+1)*N1/P-1]}}};
        h_out[i] = $signed'{h_out[i]};
        h_out[i] = min(max(h_out[i], 0), 255);
    end

    // Capa 2: Acumuladores y multiplicadores de pesos
    for (int i = 0; i < N1/P; i++) begin
        for (int j = 0; j < P; j++) begin
            accum[j] <= h_out[i];
        end
    end

    // Ajustar sesgo y normalizar a [0,255]
    for (int i = 0; i < N2/P; i++) begin
        h_out[N1/P+i] <= {{WA{h_out[(i+1)*N2/P-1]}}, {WA{h_out[i]}}};
        h_out[N1/P+i] = $signed'{h_out[N1/P+i]};
        h_out[N1/P+i] = min(max(h_out[N1/P+i], 0), 255);
    end

    // Encontrar argmax
    argmax <= $signed'{h_out};
end

endmodule
