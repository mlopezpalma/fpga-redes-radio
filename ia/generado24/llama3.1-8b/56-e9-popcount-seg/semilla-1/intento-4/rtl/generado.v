// Módulo PopCountSeg: calcula el número de unos en x con latencia 2
module PopCountSeg #(parameter N = 64, W = $clog2(N) + 1)
(
    input  clk,
    input  rst_n, // Reset síncrono activo a nivel bajo
    input  [N-1:0] x,
    output reg [W-1:0] c
);

// Etapa 1: calcula cuatro popcount de N/4 bits y los registra
reg [3:0][7:0] popcounts;

always @(posedge clk or negedge rst_n)
if (~rst_n) begin
    for (int i = 0; i < 4; i++) begin
        popcounts[i] = 'd0;
    end
end else begin
    // Calcula el número de unos en cada cuarteto de 16 bits
    for (int i = 0; i < 4; i++) begin
        popcounts[i] = count_ones(x[(i+1)*N/4-1:i*N/4]);
    end
end

// Etapa 2: suma los cuatro popcount y registra la suma
reg [7:0] sum_popcounts;

always @(posedge clk or negedge rst_n)
if (~rst_n) begin
    sum_popcounts <= 'd0;
end else begin
    // Suma los cuatro popcount
    for (int i = 0; i < 8; i++) begin
        sum_popcounts[i] = popcounts[3][i] + popcounts[2][i] + popcounts[1][i] + popcounts[0][i];
    end
end

// Calcula el número de unos en la suma y registra la salida
always @(posedge clk or negedge rst_n)
if (~rst_n) begin
    c <= 'd0;
end else begin
    // Calcula el número de unos en la suma
    c = count_ones(sum_popcounts);
end

// Función auxiliar para calcular el número de unos en un valor
function [7:0] count_ones (input [7:0] x);
begin
    count_ones = {x[7], x[6], x[5], x[4], x[3], x[2], x[1], x[0]};
end

// Función auxiliar para calcular el número de unos en un valor
function [31:0] count_ones (input [31:0] x);
begin
    count_ones = x - (~x + 1);
end

endmodule
