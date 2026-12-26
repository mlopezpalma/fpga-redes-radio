module neurona_gamma #(parameter N=16, BT=10) (
    input clk,
    input rst,
    input ent_val,
    input pri,
    input ult,
    input [N-1:0] x,
    input [N-1:0] w,
    input [BT-1:0] umbral,
    input neg,
    output reg val_sal,
    output reg h,
    output wire [BT-1:0] cuenta
);

reg [N-1:0] msk;
reg [N+1:0] cnt;

always @(posedge clk) begin
    if (rst) begin
        cnt <= 0;
        val_sal <= 0;
        h <= 0;
    end else if (ent_val) begin
        cnt <= cnt + popcount(msk);
    end else if (pri) begin
        msk <= 0;
    end else if (ult) begin
        if (!neg) begin
            h <= (cnt >= umbral[BT-1]) ? 1 : 0;
        end else begin
            h <= (cnt <= umbral[BT-1]) ? 1 : 0;
        end
    end
end

always @(posedge clk) begin
    if (!rst && !pri) begin
        for (int i = N; i > 0; i--) begin
            cnt[i] <= cnt[i+1];
        end
        cnt[0] <= popcount(msk);
    end
end

assign h = ((cnt >= umbral[BT-1]) && !neg) || ((cnt <= umbral[BT-1]) && neg);

function [N-1:0] popcount(input [N-1:0] x);
    reg [N+1:0] cnt = 0;
    for (int i = 0; i < N; i++) begin
        cnt <= cnt + x[i];
    end
    return cnt[N-1:0];
endfunction

always @(posedge clk) begin
    if (!rst && !pri) begin
        cuenta <= cnt[BT-1:0];
    end
end

endmodule
