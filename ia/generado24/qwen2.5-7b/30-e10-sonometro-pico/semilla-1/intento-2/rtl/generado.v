module sonometro_pico #(
    parameter W = 16, K = 12
) (
    input wire clk,
    input wire rst,
    input wire [W-1:0] x,
    input wire x_val,
    output reg [15:0] nivel,
    output reg [15:0] pico,
    output reg nivel_val,
    output reg pico_val
);

localparam T = 6, F = 8, S = 4;
localparam C = (10 * $clog2(2) * 16 * 2 ** S / 2 ** F);
localparam A = W + K;

reg [A-1:0] norm;
reg [T-1:0] m;
reg [F-1:0] lr;
reg [S-1:0] db;

function [15:0] a_db(input reg [W-1:0] s, input reg [K-1:0] ofs);
    if (s == 0) begin
        a_db = 0;
    end else begin
        reg [A-1:0] e;
        assign e = $clog2(s) - 1;
        assign norm = {W{1'b0}} << (A - 1 - e) | s >> (e + 1);
        assign m = (norm >> (A - 1 - T)) & ((1 << T) - 1);
        assign lr = (e << F) + db[m] - (ofs << F);
        a_db = {C{1'b0}} + (lr * C + (1 << (S - 1))) >> S;
    end
endfunction

always @(posedge clk or posedge rst) begin
    if (rst) begin
        nivel <= 0;
        pico <= 0;
        nivel_val <= 0;
        pico_val <= 0;
    end else if (x_val) begin
        reg [2*K-1:0] max_sq, sum_sq;
        for (integer i = 0; i < K; i = i + 1) begin
            sum_sq = sum_sq + x * x;
        end
        assign max_sq = {K{1'b0}} << (2 * K - 1) | x * x;
        db <= a_db(sum_sq, K + 2);
        nivel <= db;
        pico <= a_db(max_sq, 2);
        nivel_val <= 1;
        pico_val <= 1;
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        nivel <= 0;
        pico <= 0;
        nivel_val <= 0;
        pico_val <= 0;
    end else if (!x_val) begin
        nivel_val <= 0;
        pico_val <= 0;
    end
end

endmodule
