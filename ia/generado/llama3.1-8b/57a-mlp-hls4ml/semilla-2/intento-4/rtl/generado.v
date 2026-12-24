module mlp (
    input clk,
    input rst,
    input [511:0] x, // entrada x
    output reg [9:0] h, // salida de la capa ReLU
    output reg [19:0] z // salida final
);

reg [511:0] a1; // acumulador de la primera capa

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

capa_pesos_sesgos capa_pesos_sesgos_inst (
    .clk(clk),
    .rst(rst),
    .W2(W2),
    .b2(b2),
    .a1(a1),
    .z(z)
);

capa_relu capa_relu_inst (
    .clk(clk),
    .rst(rst),
    .a1(a1),
    .h(h)
);

endmodule
