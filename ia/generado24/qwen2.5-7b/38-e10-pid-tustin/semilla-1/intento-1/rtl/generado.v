module pid_tustin #(
    parameter W=16, C=18, F=12, FD=2, UMAX=1000, WA=48
) (
    input wire clk, rst,
    input wire [W-1:0] en, aw,
    output reg signed [W-1:0] cons, med, kp, ki, kd,
    input wire signed [W-1:0] u,
    output reg signed [W-1:0] sat,
    output reg signed [C-1:0] val
);
    localparam KI = (ki * 2**F) >> F;
    reg signed [W-1:0] e_ant, de, dprod, dfil;
    reg signed [W-1:0] acc, pt;
    reg signed [C-1:0] u_out;
    wire signed [W-1:0] vr;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            e_ant <= 0;
            de <= 0;
            dprod <= 0;
            dfil <= 0;
            acc <= 0;
            pt <= 0;
            u_out <= 0;
            sat <= 0;
            val <= 0;
        end else if (en) begin
            e_ant <= med;
            de <= med - cons;
            dprod <= kd * de;
            dfil <= {dfil[FD-1:0], (dprod - dfil) >> FD};
            acc <= KI * (e_ant + med);
            pt <= kp * (med - cons);
            u_out <= (pt + acc + dfil + 2**(F-1)) >> F;
            vr <= u_out;
            if ((u_out > UMAX && aw) || (u_out < -UMAX && aw)) begin
                sat <= 1;
                val <= 0;
            end else begin
                sat <= 0;
                val <= u_out;
            end
        end
    end

endmodule
