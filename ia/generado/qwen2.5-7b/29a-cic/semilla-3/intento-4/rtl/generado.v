module cic_dec #(parameter R=16, parameter N=4, parameter M=1, parameter WIN=16, parameter WOUT=16) (
    input wire clk,
    input wire rst,
    input signed [WIN-1:0] x,
    input wire x_val,
    output reg signed [WOUT-1:0] y,
    output reg y_val
);
    localparam B = WIN + N * $clog2(R * M);

    reg [B-1:0] ig [N-1:0];
    reg [B-1:0] dl [N-1:0][M-1:0];
    reg [B-1:0] u;
    reg cnt = 0;

    always @(posedge clk) begin
        if (rst) begin
            for (int j = 0; j < N; j = j + 1) begin
                ig[j] <= 0;
            end
            for (int k = 0; k < N; k = k + 1) begin
                dl[k][M-1:0] <= 0;
            end
            y_val <= 0;
            cnt <= 0;
        end else if (x_val) begin
            u = ig[N-1];
            for (int j = N-1; j >= 0; j = j - 1) begin
                reg temp [B-1:0];
                temp[M-2:0] = dl[j][M-3:0];
                temp[M-1] = 1'b0;
                dl[j][M-1:0] <= temp;
                if (j == 0) begin
                    u <= x + ig[N-1];
                end else begin
                    u <= u + ig[j-1];
                end
            end
            for (int k = 0; k < N; k = k + 1) begin
                reg temp [B-1:0];
                temp[M-2:0] = dl[k][M-3:0];
                temp[M-1] = u >> $clog2(M);
                dl[k][M-1:0] <= temp;
            end
            if (cnt == R-1) begin
                cnt <= 0;
                y_val <= 1;
                y <= u >> WOUT;
            end else begin
                cnt <= cnt + 1;
            end
        end else begin
            ig <= ig;
            dl <= dl;
            u <= {B{1'b0}};
            y_val <= 0;
        end
    end
endmodule
