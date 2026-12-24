module cic_dec #(parameter R=16, parameter N=4, parameter M=1, parameter WIN=16, parameter WOUT=16) (
    input wire clk,
    input wire rst,
    input signed [WIN-1:0] x,
    input wire x_val,
    output reg signed [WOUT-1:0] y,
    output reg y_val
);
    localparam B = WIN + N * $clog2(R * M);

    reg signed [B-1:0] ig [N];
    reg signed [B-1:0] dl [N][M];
    reg cnt;

    always @(posedge clk) begin
        if (rst) begin
            for (int i = 0; i < N; i = i + 1) begin
                ig[i] <= 0;
                dl[i][0] <= 0;
            end
            y <= 0;
            cnt <= 0;
            y_val <= 0;
        end else if (!rst && x_val) begin
            for (int i = 0; i < N; i = i + 1) begin
                ig[i] <= ig[i] + (ig[i - 1] & ((1 << B) - 1));
                dl[i][cnt % M] <= ig[i];
            end
            if (cnt == R - 1) begin
                reg [B-1:0] u;
                u <= ig[N - 1];
                for (int k = 0; k < N; k = k + 1) begin
                    u &= ((1 << B) - 1);
                    y_val <= (k == N - 1);
                    if (y_val)
                        y <= u >> WOUT;
                    u <= u - dl[k][M - 1];
                end
            end else begin
                cnt <= cnt + 1;
                y_val <= 0;
                y <= 0;
            end
        end
    end
endmodule
