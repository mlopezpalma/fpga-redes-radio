// 18.8: 18a con ±x registrado antes del lazo: la negación sale del camino
// crítico del acumulador. Latencia 2 de x_val a y; rst síncrono.
module integrador_xs #(
    parameter W = 16,                    // bits de x, con signo
    parameter A = 20                     // bits del acumulador, A > W
) (
    input  wire                clk,
    input  wire                rst,
    input  wire signed [W-1:0] x,
    input  wire                x_val,
    input  wire                resta,    // 1: acc - x
    output reg  signed [A-1:0] y,
    output reg                 sat
);
    localparam signed [A+1:0] LIM = (1 <<< (A - 1)) - 1;
    reg  signed [W:0]   xs_r;            // etapa 1: ±x en W+1 bits
    reg                 v1;
    wire signed [A+1:0] s = y + xs_r;    // etapa 2: el lazo solo suma y compara

    always @(posedge clk) begin
        xs_r <= resta ? -$signed({x[W-1], x}) : $signed({x[W-1], x});
        if (rst) begin
            v1  <= 1'b0;
            y   <= 0;
            sat <= 1'b0;
        end else begin
            v1 <= x_val;
            if (v1) begin
                if (s > LIM) begin
                    y   <= LIM[A-1:0];
                    sat <= 1'b1;
                end else if (s < -LIM) begin
                    y   <= -LIM[A-1:0];
                    sat <= 1'b1;
                end else begin
                    y   <= s[A-1:0];
                    sat <= 1'b0;
                end
            end
        end
    end
endmodule
