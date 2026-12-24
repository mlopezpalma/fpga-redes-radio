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
            ig <= {N{1'b0}};
            dl <= {{N{B{1'b0}}}};
            y_val <= 0;
            cnt <= 0;
        end else begin
            if (x_val) begin
                for (int j = N-1; j >= 0; j--) begin
                    ig[j] <= (j == 0 ? x : ig[j-1]) + ig[j];
                end
                u = ig[N-1];
                for (int k = 0; k < N; k++) begin
                    dl[k][M-2:0] <= {dl[k][M-3:0], 1'b0};
                    dl[k][M-1] <= (u >> $clog2(M)) - dl[k][M-1];
                    u = dl[k][M-1];
                end
            end else begin
                ig <= ig;
                dl <= dl;
                u <= {B{1'b0}};
            end
            if (cnt == R) begin
                cnt <= 0;
                y_val <= 1;
                y <= u >> WOUT;
            end else begin
                y_val <= 0;
            end
            cnt <= cnt + 1;
        end
    end
endmodule
