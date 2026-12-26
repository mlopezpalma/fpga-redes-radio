module pid_tustin #(parameter W=16, parameter C=18, parameter F=12, parameter FD=2, parameter UMAX=1000, parameter WA=48) (
    input wire clk,
    input wire rst,
    input signed [W-1:0] en,
    input signed [C-1:0] aw,
    output reg signed [W-1:0] cons,
    input signed [W-1:0] med,
    input signed [C-1:0] kp,
    input signed [C-1:0] ki,
    input signed [C-1:0] kd,
    output reg signed [W-1:0] u,
    output reg sat,
    output reg val
);
    localparam KI = (ki << F) >> 1;
    reg signed [W-1:0] e, e_ant, de, pt, acc, dfil, s, v, vr;
    wire signed [W-1:0] u_out;
    reg sat_alto, sat_bajo;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cons <= 0;
            e_ant <= 0;
            de <= 0;
            acc <= 0;
            dfil <= 0;
            u_out <= 0;
            v <= 0;
            vr <= 0;
            sat_alto <= 0;
            sat_bajo <= 0;
            sat <= 0;
            val <= 0;
        end else begin
            cons <= en;

            e <= med - cons;
            de <= cons - med_ant;
            pt <= kp * e;
            acc <= acc + KI * (e + e_ant);
            dfil <= {dfil[FD-1:0], (kd * de - dfil) >> FD};
            s <= acc + dfil;

            u_out <= pt + s;
            vr <= (u_out + 2**(F-1)) >> F;

            if ((sat_alto && e > 0) || (sat_bajo && e < 0)) begin
                sat_alto <= 1'b0;
                sat_bajo <= 1'b0;
            end else if (!aw || !sat_alto || !sat_bajo) begin
                s = {WA{1'b0}};
                if (e > 0) begin
                    s[W-1:0] = UMAX;
                    sat_alto <= 1'b1;
                end else if (e < 0) begin
                    s[W-1:0] = -UMAX;
                    sat_bajo <= 1'b1;
                end else begin
                    s[W-1:0] = vr;
                end
            end

            u <= {W{1'b0}};
            if (u_out > UMAX) begin
                u[W-1:0] = UMAX;
                sat_alto <= 1'b1;
            end else if (u_out < -UMAX) begin
                u[W-1:0] = -UMAX;
                sat_bajo <= 1'b1;
            end else begin
                u[W-1:0] = vr;
            end

            med_ant <= cons;

            val <= en;
        end
    end
endmodule
