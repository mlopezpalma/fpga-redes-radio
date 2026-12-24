`timescale 1ns / 1ps

module mlp (
    input clk,
    input rst,
    input [511:0] x, // entrada x
    output reg [9:0] h, // salida de la capa ReLU
    output reg [19:0] z // salida final
);

reg [511:0] a1; // acumulador de la primera capa

module capa_entrada (
    input clk,
    input rst,
    input [511:0] x, // entrada x
    output reg [511:0] a1); // salida de la capa de entrada

module capa_pesos_sesgos (
    input clk,
    input rst,
    input [7:0] W2, // pesos de la segunda capa
    input [7:0] b2, // sesgos de la segunda capa
    input [511:0] a1, // entrada de la segunda capa
    output reg [19:0] z); // salida final

module capa_relu (
    input clk,
    input rst,
    input [511:0] a1, // entrada de la capa ReLU
    output reg [9:0] h); // salida de la capa ReLU

// Definición de las entradas y salidas de cada capa
assign a1 = x;

module capa_entrada (
    input clk,
    input rst,
    input [511:0] x, // entrada x
    output reg [511:0] a1); // salida de la capa de entrada

always @(posedge clk) begin
    if (rst) begin
        a1 <= 0;
    end else begin
        a1 <= x;
    end
end

module capa_pesos_sesgos (
    input clk,
    input rst,
    input [7:0] W2, // pesos de la segunda capa
    input [7:0] b2, // sesgos de la segunda capa
    input [511:0] a1, // entrada de la segunda capa
    output reg [19:0] z); // salida final

always @(posedge clk) begin
    if (rst) begin
        z <= 0;
    end else begin
        z <= a1 * W2 + b2 << desp_b2;
    end
end

module capa_relu (
    input clk,
    input rst,
    input [511:0] a1, // entrada de la capa ReLU
    output reg [9:0] h); // salida de la capa ReLU

always @(posedge clk) begin
    if (rst) begin
        h <= 0;
    end else begin
        h <= $signed(a1 >> desp_h);
    end
end

// Definición de las entradas y salidas del módulo principal
assign z = {z[19:12], z[11:4], z[3:0]};

always @(posedge clk) begin
    if (rst) begin
        a1 <= 0;
    end else begin
        a1 <= x;
    end
end

// Definición de la capa de entrada
capa_entrada capa_entrada_inst (
    .clk(clk),
    .rst(rst),
    .x(x),
    .a1(a1)
);

// Definición de la capa de pesos y sesgos
always @(posedge clk) begin
    if (rst) begin
        z <= 0;
    end else begin
        z <= a1 * W2 + b2 << desp_b2;
    end
end

capa_pesos_sesgos capa_pesos_sesgos_inst (
    .clk(clk),
    .rst(rst),
    .W2(W2),
    .b2(b2),
    .a1(a1),
    .z(z)
);

// Definición de la capa ReLU
always @(posedge clk) begin
    if (rst) begin
        h <= 0;
    end else begin
        h <= $signed(a1 >> desp_h);
    end
end

capa_relu capa_relu_inst (
    .clk(clk),
    .rst(rst),
    .a1(a1),
    .h(h)
);

endmodule
