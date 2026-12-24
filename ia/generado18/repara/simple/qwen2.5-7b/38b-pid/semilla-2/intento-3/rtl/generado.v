module pid #(
    parameter W=16,
    parameter C=18,
    parameter F=12,
    parameter FD=2,
    parameter UMAX=1000,
    parameter WA=48
) (
    input wire clk,
    input wire rst,
    input wire en,
    input wire [W-1:0] cons,
    input wire [W-1:0] med_ant,
    output reg u,
    output reg sat,
    output reg val,
    output reg [W-1:0] fase,
    output reg [2*W+3:0] prod_s, // 2*W for W bits and 3 for the sign bit
    output reg [WA:0] acc_s,
    output reg [W-1:0] u_s
);
    localparam WP = W + 1 + C;
    localparam L = UMAX << F;

    reg [W-1:0] med, acc, dfil, e, de, pt, inc, s, dprod, v, vr;
    wire [C-1:0] aw = (sat == 1) ? 0 : 1;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            med <= 0;
            acc <= 0;
            dfil <= 0;
            sat <= 0;
            u <= 0;
            val <= 0;
            fase <= 0;
            prod_s <= 0;
            acc_s <= 0;
            u_s <= 0;
        end else if (en) begin
            e <= cons - med;
            de <= med_ant - med;
            med <= med_ant;

            pt <= {kp, {C{1'b0}}} * e;
            inc <= {ki, {C{1'b0}}} * e;
            dprod <= {kd, {C{1'b0}}} * de >> FD;

            s = acc + inc;
            if (aw == 1) begin
                if (s > L) begin
                    s <= L;
                end else if (s < -L) begin
                    s <= -L;
                end
            end

            dfil <= {dfil, dprod} >> FD;

            v = pt + s + dfil + 2**(F-1);
            vr = v >> F;

            sat <= (vr > UMAX || vr < -UMAX) ? 1 : 0;
            u <= (vr > UMAX) ? UMAX :
                 (vr < -UMAX) ? -UMAX : vr;

            val <= 1; // Val siempre sube a la latencia esperada
            fase <= en + med_ant + kp + ki + kd + aw + e + de;
            prod_s <= {pt, inc, dprod};
            acc_s <= s;
            u_s <= u;
        end
    end

endmodule
