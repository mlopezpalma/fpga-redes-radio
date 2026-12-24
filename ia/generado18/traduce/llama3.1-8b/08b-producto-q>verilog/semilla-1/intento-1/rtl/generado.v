module producto_q (
    input wire clk,
    input wire rst,
    input signed [W-1:0] a,
    input signed [W-1:0] b,
    output reg signed [W-1:0] y
);

parameter W = 16;   // bits de a, b e y (con signo)
parameter F = 15;   // bits fraccionarios

localparam L = W - F - 1;          // índice del bit de signo
typedef signed [2*L + 1:0] q_t;     // formato de a, b e y
reg [2*L+1:0] p;                    // producto exacto

initial begin
    $readmemh("producto_q.hex", p);
end

always @(posedge clk)
begin
    if (rst == 1'b1)
    begin
        p <= {W{1'b0}};
        y <= {W{1'b0}};
    end
    else
    begin
        // etapa 1: producto exacto (un DSP)
        p <= a * b;
        // etapa 2: vuelta al formato de salida
        y <= resize(p, L, -F, fixed_saturate, fixed_round);
    end
end

endmodule
