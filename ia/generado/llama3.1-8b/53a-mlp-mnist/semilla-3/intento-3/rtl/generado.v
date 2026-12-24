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
        integer k;
        for (k = 0; k < P; k++) begin
            accum[k] <= accum[k] + w[P-1-k][i];
        end
        h_out[i] <= $signed'{accum[0]};
        h_out[i] = min(max(h_out[i], 0), 255);
    end

    // Capa 2: Acumuladores y multiplicadores de pesos
    for (int i = 0; i < N1/P; i++) begin
        integer k;
        for (k = 0; k < P; k++) begin
            accum[k] <= accum[k] + w[P-1-k][N1/P+i];
        end
        h_out[N1/P+i] <= $signed'{accum[0]};
        h_out[N1/P+i] = min(max(h_out[N1/P+i], 0), 255);
    end

    // Encontrar argmax
    integer max_val;
    for (int i = 0; i < N2/P; i++) begin
        max_val = h_out[i];
        for (int j = i+1; j < N2/P; j++) begin
            if ($signed'{h_out[j]} > max_val) begin
                max_val = $signed'{h_out[j]};
            end
        end
        argmax <= {i*10 + 8'd0};
    end

endmodule
