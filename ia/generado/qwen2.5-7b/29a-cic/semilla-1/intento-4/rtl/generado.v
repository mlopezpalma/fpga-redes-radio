module cic_dec #(
    parameter R = 16,
    parameter N = 4,
    parameter M = 1,
    parameter WIN = 16,
    parameter WOUT = 16
) (
    input logic clk,
    input logic rst,
    input signed [WIN-1:0] x,
    input logic x_val,
    output reg signed [WOUT-1:0] y,
    output logic y_val
);

    localparam B = WIN + N * $clog2(R * M);
    
    // Integradores segmentados
    reg signed [B-1:0] ig[N-1:0];
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            for (int i = 0; i < N; i = i + 1) begin
                ig[i] <= 0;
            end
        end else if (x_val) begin
            for (int j = N-1; j > 0; j = j - 1) begin
                ig[j] <= ig[j-1];
            end
            ig[0] <= x + ig[0];
        end
    end

    // Peines de retardo M
    reg signed [B-1:0] dl[N-1:0][M-1:0];
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            for (int i = 0; i < N; i = i + 1) begin
                for (int k = 0; k < M; k = k + 1) begin
                    dl[i][k] <= 0;
                end
            end
        end else if (x_val) begin
            for (int j = N-1; j > 0; j = j - 1) begin
                for (int k = M-1; k > 0; k = k - 1) begin
                    dl[j][k] <= dl[j][k-1];
                end
            end
            for (int k = M-1; k > 0; k = k - 1) begin
                dl[0][k] <= dl[0][k-1];
            end
        end
    end

    // Diezmador
    reg [N:0] cnt;
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            for (int i = 0; i < N+1; i = i + 1) begin
                cnt[i] <= 0;
            end
            y_val <= 0;
        end else if (x_val && cnt[N] == R-1) begin
            y_val <= 1;
            for (int j = N-1; j >= 0; j = j - 1) begin
                dl[j][M-1] <= ig[j];
            end
            signed [B-WOUT-1:0] u = {dl[N-1][M-1], {WOUT{1'b0}}};
            for (int k = N-1; k >= 0; k = k - 1) begin
                u <= u + dl[k][0];
            end
            y <= u >> WOUT;
            cnt <= 0;
        end else if (x_val) begin
            cnt <= cnt + 1;
        end else begin
            y_val <= 0;
        end
    end

endmodule
