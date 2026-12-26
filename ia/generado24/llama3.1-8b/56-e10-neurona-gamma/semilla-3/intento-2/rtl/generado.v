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
    output reg [BT-1:0] cuenta
);

reg [N-1:0] msk;
reg [N-1:0] pc;

always @(posedge clk) begin
    if (rst) begin
        pc <= 0;
        cuenta <= 0;
        val_sal <= 0;
        h <= 0;
    end else if (ent_val) begin
        pc <= pc + popcount(msk);
    end else if (pri) begin
        msk <= 0;
    end else if (ult) begin
        if (!neg) begin
            h <= (pc >= umbral[BT-1]) ? 1 : 0;
        end else begin
            h <= (pc <= umbral[BT-1]) ? 1 : 0;
        end
    end
end

reg [N:0] cnt;

always @(posedge clk) begin
    if (!rst) begin
        for (int i = 0; i < N; i++) begin
            cnt[i+1] <= msk[i];
        end
        cnt[N] <= 0;
    end
end

assign cuenta = cnt[N-1:0];

always_comb begin
    if (!neg) begin
        val_sal <= (pc >= umbral[BT-1]) ? 1 : 0;
    end else begin
        val_sal <= (pc <= umbral[BT-1]) ? 1 : 0;
    end
end

function [N-1:0] popcount(input [N-1:0] x);
    reg [N+1:0] cnt = 0;
    for (int i = 0; i < N; i++) begin
        cnt <= cnt + x[i];
    end
    return cnt[N-1:0];
endfunction

endmodule
