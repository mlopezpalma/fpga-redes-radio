module pid_tustin #(parameter W=16, parameter C=18, parameter F=12, parameter FD=2, parameter UMAX=1000, parameter WA=48) (
    input wire clk,
    input wire rst,
    input signed [W-1:0] en,
    input signed [C-1:0] aw,
    output reg signed [W-1:0] cons,
    input signed [C-1:0] med,
    input signed [C-1:0] kp,
    input signed [C-1:0] ki,
    input signed [C-1:0] kd,
    output signed [W-1:0] u,
    output reg sat,
    output reg val
);
    localparam KiT = (ki * 2**F) >> F;
    reg signed [W-1:0] e, e_ant, de, acc, dfil, pt, s;
    reg [C-1:0] t;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cons <= 0;
            u <= 0;
            sat <= 0;
            val <= 0;
            e_ant <= 0;
            acc <= 0;
            dfil <= 0;
            t <= 0;
        end else if (en == 1) begin
            case (t)
                0: begin
                    de = med - e;
                    pt = kp * (med - e);
                    s = KiT * (med + e_ant);
                    acc = s;
                    dfil = {FD{kd[FD-1]}};
                end
                1: begin
                    acc += KiT * (e + e_ant);
                    dfil = (dfil + (kd * de - dfil) >>> FD) >>> 1;
                end
                2, 3, 4: begin
                    u = (pt + acc + dfil + 2**(F-1)) >>> F;
                    if (u > UMAX || u < -UMAX) sat <= 1;
                    else sat <= 0;
                    val <= t == 4 ? 1 : 0;
                end
            endcase
            e_ant <= med;
            e = med;
            t <= t + 1;
        end
    end
endmodule
