module fir_ts #(
    parameter N = 41,
    parameter WX = 16,
    parameter WC = 18,
    parameter FRAC = 17,
    parameter WA = 34,
    parameter WO = 16,
    parameter SIMETRICO = 1,
    localparam WPR = WC + FRAC
) (
    input clk,
    input rst,
    input [WX-1:0] x,
    input x_val,
    output reg [WO-1:0] y,
    output reg y_val
);
    parameter K_MAX = (N/2)-1;
    reg [WPR-1:0] coef [K_MAX];
    initial $readmemh("fir_coef.hex", coef);

    reg [WX-1:0] x_reg [N-1:0];
    reg x_val_reg [N-1:0];

    wire signed [WA-1:0] prod [K_MAX];
    reg [WA-1:0] sum_partial [N-1:0];

    always @(posedge clk) begin
        if (rst) begin
            y <= 0;
            y_val <= 0;
            for (int k = 0; k < N; k = k + 1) begin
                x_reg[k] <= 0;
                x_val_reg[k] <= 0;
                sum_partial[k] <= 0;
            end
        end else if (x_val) begin
            for (int k = 0; k < N; k = k + 1) begin
                x_reg[k] <= x;
                x_val_reg[k] <= x_val;
            end
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            y_val <= 0;
        end else if (x_val && ((N-1)/2 < K_MAX)) begin
            for (int k = 0; k <= K_MAX; k = k + 1) begin
                prod[k] <= x_reg[k] * coef[k];
            end
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (int k = 0; k < N; k = k + 1) begin
                sum_partial[k] <= 0;
            end
        end else if ((N-1)/2 < K_MAX && x_val) begin
            for (int k = 0; k <= K_MAX; k = k + 1) begin
                int s = $signed(sum_partial[N-k-1]) + $signed(prod[k]);
                sum_partial[N-k-1] <= {sum_partial[N-k-1][WA-2:0], s[WA]};
            end
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            y_val <= 0;
        end else if ((N-1)/2 < K_MAX && x_val) begin
            int s = $signed(sum_partial[0]);
            reg [WO:0] res;
            res = {s[(WA+FRAC):0], 1'b0};
            if (s[(WA+FRAC)] == 1) begin
                res += 2**FRAC;
            end
            y <= res[WO-1:0];
            y_val <= 1;
        end else begin
            y_val <= 0;
        end
    end
endmodule
