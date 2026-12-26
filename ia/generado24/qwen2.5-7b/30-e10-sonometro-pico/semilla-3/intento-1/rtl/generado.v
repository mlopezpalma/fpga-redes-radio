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

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            nivel <= 0;
            pico <= 0;
        end else if (x_val) begin
            e = $clog2($signed(x)) - 1;
            norm_reg = {W{1'b0}} << (W + K - 1 - e) & {(W+K){1'b1}};
            m = (norm_reg >> (W + K - 1 - T)) & {(T){1'b1}};
            lr = (e << F) + $signed(tabla()[m]) - ((K + 2 * W - 3) << F);
            nivel_reg = (lr * C + (1 << (S - 1))) >> S;
            pico_reg = (max_tabulated($unsigned(x*x)) * C + (1 << (S - 1))) >> S;
        end
    end

    reg [W-1:0] max_tabulated (0:4095);
    initial begin
        for (int i = 0; i < 4096; i++)
            max_tabulated[i] = tabla()[i];
    end

    always @(posedge clk or posedge rst) begin
        if (rst)
            nivel <= 0;
        else
            nivel <= nivel_reg;
    end

    always @(posedge clk or posedge rst) begin
        if (rst)
            pico <= 0;
        else
            pico <= pico_reg;
    end

    function [W-1:0] max_tabulated (input [7:0] x);
        return x;
    endfunction

endmodule

function [T-1:0] tabla (input t=6, f=8);
    localparam a = 2 * W + K;
    reg [a-1:0] norm;
    reg signed [t-1:0] e, m, lr;
    integer i;

    for (i = 0; i < 4096; i++) begin
        if (i == 0)
            norm = 0;
        else
            norm = {W{1'b0}} << (a - $clog2(i)) & {(a){1'b1}};
        m = (norm >> (a - T)) & {(T){1'b1}};
        e = $clog2(i) - 1;
        lr = (e << f) + i - ((K + 2 * W - 3) << f);
        tabla[i] = (lr * C + (1 << (S - 1))) >> S;
    end
endfunction

