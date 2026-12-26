module sonometro_pico #(parameter W=16, K=12) (
    input wire clk,
    input wire rst,
    input wire signed [W-1:0] x,
    input wire x_val,
    output reg signed [W-1:0] nivel,
    output reg signed [W-1:0] pico
);
    localparam T = 6;
    localparam F = 8;
    localparam S = 16;

    localparam C = (10 * $clog2(2) * W * 2**S / 2**F);

    reg [W-1:0] norm, m, lr, nivel_reg, pico_reg;
    reg signed [T-1:0] e;
    reg [W+K-1:0] norm_reg;

    // Definición de la función tabla
    function [T-1:0] tabla (input integer x);
        localparam a = 2 * W + K;
        reg [a-1:0] norm;
        reg signed [T-1:0] e, m, lr;

        if (x == 0)
            norm = 0;
        else
            norm = {W{1'b0}} << (a - $clog2(x)) & {(a){1'b1}};
        m = (norm >> (a - T)) & {(T){1'b1}};
        e = $clog2(x) - 1;
        lr = (e << F) + x - ((K + 2 * W - 3) << F);
        return (lr * C + (1 << (S - 1))) >> S;
    endfunction

    // Definición de la tabla precalculada
    reg [W-1:0] max_tabulated [4095:0];
    initial begin
        for (int i = 0; i < 4096; i++)
            max_tabulated[i] = tabla(i);
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            nivel <= 0;
            pico <= 0;
        end else if (x_val) begin
            e = $clog2($signed(x)) - 1;
            norm_reg = {W{1'b0}} << (W + K - 1 - e) & {(W+K){1'b1}};
            m = (norm_reg >> (W + K - 1 - T)) & {(T){1'b1}};
            lr = (e << F) + tabla(m) - ((K + 2 * W - 3) << F);
            nivel_reg = (lr * C + (1 << (S - 1))) >> S;
            pico_reg = (tabla(max_tabulated($unsigned(x*x)) * C + (1 << (S - 1)))) >> S;
        end
    end

endmodule
