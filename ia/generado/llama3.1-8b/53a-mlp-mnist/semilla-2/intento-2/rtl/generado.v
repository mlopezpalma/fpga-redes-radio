module mlp (
    input [63:0] ent_val,
    output reg [7:0] h_out
);

parameter N0 = 784;
parameter N1 = 32;
parameter N2 = 10;
parameter P = 8;
parameter WA = 32;

reg [WA-1:0] w1 [N1-1:0];
wire [P-1:0] a_p [N1-1:0];

// Capa 1
reg [P-1:0] s1_out [N1-1:0];
always @(ent_val) begin
    for (int i = 0; i < N1; i++) begin
        // Carga el sesgo en el primer término
        a_p[i][0] = ent_val[WA-2:P*8+WA-2] + {P{1'b1}};
        // Multiplica cada píxel con P pesos y acumula en P acumuladores
        for (int j = 1; j < P; j++) begin
            a_p[i][j] = ent_val[j*WA:P*j*8+WA-2] * w1[i][j];
        end
    end
end

// Reducción de la capa 1
reg [P-1:0] s1_out_temp [N1-1:0];
reg [7:0] h_out_temp;
always @(posedge clk) begin
    for (int i = 0; i < N1; i++) begin
        // Acumula en P acumuladores
        s1_out_temp[i] = {a_p[i][P-1], a_p[i][P-2], ..., a_p[i][0]};
    end
end

// Capa 2
reg [WA-1:0] w2 [N2-1:0];
wire [P-1:0] h_p [N2-1:0];

always @(posedge clk) begin
    for (int i = 0; i < N2; i++) begin
        // Carga el sesgo en el primer término
        h_p[i][0] = s1_out_temp[WA-2:P*8+WA-2] + {P{1'b1}};
        // Multiplica cada píxel con P pesos y acumula en P acumuladores
        for (int j = 1; j < P; j++) begin
            h_p[i][j] = s1_out_temp[j*WA:P*j*8+WA-2] * w2[i][j];
        end
    end
end

// Reducción de la capa 2 y obtención del resultado final
reg [P-1:0] h_p_temp [N2-1:0];

always @(posedge clk) begin
    // Acumula en P acumuladores
    for (int i = 0; i < N2; i++) begin
        h_p_temp[i] = {h_p[i][P-1], h_p[i][P-2], ..., h_p[i][0]};
    end
end

// Obtención del resultado final con argmax
always @(posedge clk) begin
    // Busca el valor máximo en la salida de la capa 2
    integer max_idx;
    for (int i = 0; i < N2; i++) begin
        if (h_p_temp[i][P-1] > h_p_temp[max_idx][P-1]) begin
            max_idx = i;
        end
    end
    // Aplica la función de activación
    h_out = {7{h_p_temp[max_idx][0] >> 8}};
end

// Inicialización de la BRAM
initial begin
    $readmemh("w1.hex", w1);
end

endmodule
