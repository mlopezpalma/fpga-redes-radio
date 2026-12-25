module agc_log #(
    parameter W = 12, 
    parameter GW = 16, 
    parameter GF = 8, 
    parameter SL = 15, 
    parameter REF = 512
) (
    input wire clk,
    input wire rst,
    input signed [W-1:0] ent,
    output reg signed [W-1:0] sal,
    output reg [GW-1:0] gan
);

localparam AB = GW + SL;
localparam ACC_MIN = 2**SL;
localparam LIM = 2**(W - 1) - 1;

reg [AB-1:0] acc;
reg [GF-1:0] p;
reg signed [W-1:0] y;

initial begin
    acc <= 2**GF << SL;
    p <= 0;
    y <= 0;
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        sal <= 0;
        gan <= 0;
        acc <= ACC_MIN;
        p <= 0;
        y <= 0;
    end else begin
        reg signed [W-1:0] tmp_y;
        tmp_y = {ent[W-1], ent[0:1]} - LIM; // Sign extension and clamp to [-LIM, LIM]
        y <= tmp_y;
        p <= (acc >> SL) * y;
        sal <= {y[W-1], y[W-2:0]}; // Saturate
        gan <= (acc + ((acc >> SL) * (REF - abs(y)))) >> SL;
        acc <= max(ACC_MIN, min((1 << AB) - 1, acc + ((acc >> SL) * (REF - abs(y)))));
    end
end

function signed [W-1:0] sat(signed [W-1:0] x);
    if (x < -LIM) begin
        return -LIM;
    end else if (x > LIM) begin
        return LIM;
    end else begin
        return x;
    end
endfunction

function unsigned max(unsigned a, unsigned b);
    if (a >= b) begin
        return a;
    end else begin
        return b;
    end
endfunction

endmodule
