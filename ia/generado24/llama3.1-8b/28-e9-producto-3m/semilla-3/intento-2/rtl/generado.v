module fft_etapa #(parameter N = 28,
                   parameter W = 10,
                   parameter ESCALA = 1,
                   parameter INVERSA = 0)
(
    input  [W-1:0] ur, ui, wr, wi,
    input        clk, rst, // Agregue las señales de entrada
    output [2*(W+1)-1:0] producto
);

reg [W-1:0] k1, k2, k3;

always @(posedge clk) begin
    if (rst) begin
        producto <= 'b0;
    end else begin
        // Tres multiplicaciones en vez de cuatro
        k1 = wr * (ur + ui);
        k2 = ur * (wi - wr);
        k3 = ui * (wr + wi);

        // Calcula el resultado real y imaginario
        producto <= {k1[2*(W+1)-1:W], k2[W-1:0]};
    end
end

endmodule

module fft #(parameter N = 28,
            parameter W = 10)
(
    input  [W-1:0] ur, ui, wr, wi,
    input        clk, rst, // Agregue las señales de entrada
    output [2*(W+1)-1:0] producto
);

fft_etapa #(.N(N), .W(W)) fft_etapa_inst (
    .ur(ur),
    .ui(ui),
    .wr(wr),
    .wi(wi),
    .clk(clk),
    .rst(rst),
    .producto(producto)
);

endmodule

module fft64 #(parameter W = 10)
(
    input  [W-1:0] ur, ui, wr, wi,
    input        clk, rst, // Agregue las señales de entrada
    output [2*(W+1)-1:0] producto
);

fft #(.N(64), .W(W)) fft_inst (
    .ur(ur),
    .ui(ui),
    .wr(wr),
    .wi(wi),
    .clk(clk),
    .rst(rst),
    .producto(producto)
);

endmodule
