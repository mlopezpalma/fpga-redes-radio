module sigma_delta #(parameter W = 16, parameter ORDEN = 2, parameter G = 5) (
    input rst,
    input clk,
    input signed [W+G-1:0] w1_i,
    input signed [W+G-1:0] w2_i,
    input signed [W-1:0] x,
    output reg signed [W-1:0] y
);

reg signed [W+G-1:0] w1, w2;
reg signed [W-1:0] s;

always @(posedge clk) begin
    if (rst) begin
        w1 <= 0;
        w2 <= 0;
        y <= 1'b1; // inicializar la salida a 1 en el reset
    end else begin
        s = (ORDEN == 2) ? w2 : w1;
        y <= (~s[0]) ? 1'b1 : 1'b0; // actualizar la salida según el signo de s

        if (ORDEN == 2) begin
            w2 <= w2 + w1 - 2 * {W{~s[0]}}; // actualizar w2 con el valor correcto
        end else begin
            w1 <= w1 + x - {W{~s[0]}};
        end
    end
end

endmodule
