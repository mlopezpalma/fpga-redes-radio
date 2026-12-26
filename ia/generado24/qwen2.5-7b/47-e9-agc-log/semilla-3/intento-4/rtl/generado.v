module agc_log #(parameter W=12, GW=16, GF=8, SL=15, REF=512) (
    input wire clk,
    input wire rst,
    input wire signed [W-1:0] ent,
    output reg signed [W-1:0] sal,
    output reg [GW-1:0] gan
);
    localparam AB = GW + SL;
    localparam LIM = (1 << (W - 1)) - 1;
    localparam ACC_MIN = 1 << SL;

    reg [AB-1:0] acc;
    reg signed [W-1:0] p, y;

    always @(posedge clk) begin
        if (rst) begin
            acc <= (1 << GF) << SL;
            p <= 0;
            y <= 0;
        end else begin
            sal <= y;
            gan <= acc >> SL;

            g = acc >> SL;
            p <= ent * g;
            y <= {LIM, p[2*W-1:W]}[W-1:0];
            acc <= max(ACC_MIN, min((1 << AB) - 1, acc + g * (REF - abs(y))));
        end
    end

endmodule
