module correlador_binario #(
    parameter LN = 6,
    parameter B = 8,
    parameter W = B + LN + 1 // |y| ≤ N·2^(B−1): B − 1 + LN bits de módulo y el signo, y uno más por −(−128)
) (
    input wire clk,
    input wire rst,
    input wire val,
    input wire [B-1:0] x,
    output reg signed [W-1:0] y
);

    parameter N = 64;
    localparam LATENCIA = 3;

    reg signed [W-1:0] y_reg;
    reg signed [W-1:0] sum_reg;
    reg [LN-1:0] count_reg;
    wire signed [B-1:0] x_signed = val ? x : -x;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            y <= 0;
            y_reg <= 0;
            sum_reg <= 0;
            count_reg <= 0;
        end else if (val) begin
            if (count_reg == LN-1) begin
                sum_reg <= x_signed + sum_reg;
                count_reg <= 0;
            end else begin
                count_reg <= count_reg + 1;
            end
            y_reg <= sum_reg;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            y <= 0;
        end else if (count_reg == LN-1 && val) begin
            y <= y_reg;
        end
    end

endmodule
