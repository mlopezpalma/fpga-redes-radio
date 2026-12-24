module mlp(
    input clk,
    input rst,

    // Entrada
    input [319:0] x,

    // Salida
    output reg [9:0] clase,
    output reg [19:0] z,
    output reg [7:0] h,

    // Control de entrada
    output reg x_valido,
    output reg x_listo,

    // Control de salida
    output reg z_valido
);

// Parámetros del modelo
parameter W1 = 8'd16, b1 = 9'd10;
parameter W2 = 8'd10, b2 = 9'd20;

// Entrada en el acumulador (ap_ufixed<5,1>)
reg [319:0] x_acumulado;

// Pesos y sesgos
wire [W1-1:0] w1_w, w1_b;
wire [W2-1:0] w2_w, w2_b;

// Acumuladores de la capa 1
wire [20-1:0] a1_acumulado;

// ReLU
wire [7:0] h_relu;

// Capa 2: acumulador y salida
wire [21-1:0] z_acumulado;

// Entrada en el acumulador de la capa 1
assign x_acumulado = {x[319-5*63+4 downto 319-5*63], x_acumulado[319-5*63-1 downto 0]};

// Multiplicación y suma para la capa 1
generate
    for (genvar i=0; i<W1; i=i+1) begin: w1_gen
        wire [20-1:0] a1_i;
        assign a1_i = x_acumulado[i*5+4 downto i*5] * w1_w[i];
        assign a1_acumulado[i] = a1_acumulado[i-1] + a1_i + (w1_b[i] << b1);
    end
endgenerate

// ReLU para la capa 1
assign h_relu = {h[7:0], h_relu[7:0]};
assign h_relu[7] = a1_acumulado[W1-1] >> W2 >= (1 << W2) - 1 ? 0 : a1_acumulado[W1-1] >> W2;

// Entrada en el acumulador de la capa 2
assign z_acumulado = {z[21:0], z_acumulado[21:0]};
generate
    for (genvar i=0; i<W2; i=i+1) begin: w2_gen
        wire [20-1:0] a2_i;
        assign a2_i = h_relu[i*8+7 downto i*8] * w2_w[i];
        assign z_acumulado[i] = z_acumulado[i-1] + a2_i + (w2_b[i] << b2);
    end
endgenerate

// Salida de la red
assign clase = z_acumulado[W2-1] >> W2;
assign z = {z[19:0], z_acumulado[W2-1]};
assign h = h_relu;

// Control de entrada y salida
always @(posedge clk) begin
    if (rst) begin
        x_valido <= 1'b0;
        x_listo <= 1'b0;
        z_valido <= 1'b0;
    end else begin
        if (x_valido == 1'b0 && x[319:320] != 32'hff) begin
            x_valido <= 1'b1;
        end
        if (x_listo == 1'b0 && z_acumulado[W2-1] >> W2 >= (1 << W2) - 1) begin
            x_listo <= 1'b1;
        end
        if (z_valido == 1'b0 && z_acumulado[W2-1] >> W2 == clase) begin
            z_valido <= 1'b1;
        end
    end
end

// Entrada de los pesos y sesgos
assign w1_w = {w1[15:8], w1[7:0]};
assign w1_b = b1;
assign w2_w = {w2[9:2], w2[1:0]};
assign w2_b = b2;

endmodule
