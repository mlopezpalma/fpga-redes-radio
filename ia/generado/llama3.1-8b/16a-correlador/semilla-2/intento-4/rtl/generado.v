module correlador #(parameter LN = 6, B = 8, W = 2*B+LN) (
    input logic clk,
    input logic rst,
    input logic val,
    input signed [B-1:0] x,
    output signed [W-1:0] y,
    output logic listo
);

// Parámetros del módulo
parameter LATENCIA = 3;
parameter N = (1 << LN); // N muestras por bloque

// Registros de la etapa 1: índice k, lectura de c[k] y registro de x
reg signed [LN-1:0] k;
reg signed [B-1:0] c;

// Memoria ROM para almacenar los coeficientes
reg [B-1:0] coef [N-1:0];

initial begin
    // Carga la memoria ROM con los coeficientes del archivo "coef.hex"
    for (int i = 0; i < N; i++) begin
        coef[i] = $readmemh("coef.hex", i);
    end
end

always @(posedge clk) begin
    if (rst) begin
        k <= 0;
        c <= 0;
    end else if (val) begin
        k <= k + 1;
        c <= coef[k];
    end
end

// Registros de la etapa 2: producto registrado
reg signed [W-1:0] p;

always @(posedge clk) begin
    if (rst || !val) begin
        p <= 0;
    end else begin
        p <= c * x;
    end
end

// Registros de la etapa 3: acumulador que reinicia con el primer producto de cada bloque
reg signed [W-1:0] y_reg;

always @(posedge clk) begin
    if (rst || (!val && k == 0)) begin
        y_reg <= 0;
    end else begin
        y_reg <= p + y_reg;
    end

    // Reinicia el acumulador al final de cada bloque
    if ((k & (LN-1)) == LN-1) begin
        y_reg <= 0;
    end
end

// Salida del módulo
assign y = y_reg;

// Señalización de "listo"
reg listo_reg;

always @(posedge clk) begin
    if (rst || (!val && k == 0)) begin
        listo_reg <= 1'b0;
    end else if ((k & (LN-1)) == LN-1) begin
        listo_reg <= 1'b1;
    end else begin
        listo_reg <= 1'b0;
    end

    // Señalización de "listo" con un retraso de LATENCIA ciclos
    if (rst || (!val && k == 0)) begin
        listo <= 1'b0;
    end else if (((k & (LN-1)) == LN-1) && (LATENCIA > 0)) begin
        listo <= 1'b1;
    end else begin
        listo <= 1'b0;
    end
end

// Señalización de "listo" con un retraso de LATENCIA ciclos
always @(posedge clk) begin
    if (rst || (!val && k == 0)) begin
        listo <= 1'b0;
    end else if (((k & (LN-1)) == LN-1) && (LATENCIA > 0)) begin
        listo <= 1'b1;
    end else begin
        listo <= 1'b0;
    end
end

endmodule
