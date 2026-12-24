module 47a_sistolico (
    input  rst,
    input  clk,
    output [W * N - 1 : 0] a_col,
    output [W * K - 1 : 0] b_fila,
    output ent_val, ent_pri, ent_ult, sal_val,
    output reg [(ACC - 1) : 0] c
);

reg [N * W - 1 : 0] prod;
reg [(K + R - 1) : 0] acc;

// Registros de entrada y producto en cada PE
reg [(W - 1) : 0] a_reg [N];
reg [(W - 1) : 0] b_reg [K];

// Inicialización al reset
always @(posedge rst)
begin
    prod <= 'b0;
    acc <= 'b0;
    ent_val <= 'b0;
    ent_pri <= 'b0;
    ent_ult <= 'b0;
end

// Acción en cada ciclo del reloj
always @(posedge clk)
begin
    // Carga de registros de entrada y producto
    for (i = 0; i < N; i++)
        a_reg[i] <= {a_col[(W * i + W - 1) : (W * i)], a_reg[i][W - 1]};
    for (k = 0; k < K; k++)
        b_reg[k] <= {b_fila[(W * k + W - 1) : (W * k)], b_reg[k][W - 1]};

    // Cálculo del producto en cada PE
    if (ent_val)
    begin
        prod <= 'b0;
        for (i = 0; i < N; i++)
            for (j = 0; j < K; j++)
                prod[(N * i + j) * W : (N * i + j)] <= a_reg[i][W - 1] * b_reg[j][W - 1];
    end

    // Acumulación de productos
    if (ent_pri)
        acc[K + R - 1 : K] <= prod[(K + R - 1) : K];

    // Salida del producto final
    if (ent_ult)
        c <= acc[ACC - 1 : ACC - R];
end

// Salidas de los PE
assign sal_val = ent_ult;

// Entradas y salidas de los registros de entrada y producto
for (i = 0; i < N; i++)
    assign a_col[(W * i + W - 1) : (W * i)] = a_reg[i][W - 1];
for (k = 0; k < K; k++)
    assign b_fila[(W * k + W - 1) : (W * k)] = b_reg[k][W - 1];

endmodule
