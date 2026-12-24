module pid #(
    parameter W = 16,
    parameter C = 18,
    parameter F = 12,
    parameter FD = 2,
    parameter UMAX = 1000,
    parameter WA = 48
) (
    input wire clk, rst, en, aw,
    input wire [W-1:0] cons, med,
    input wire [C-1:0] kp, ki, kd,
    output reg [W-1:0] u,
    output reg sat, val
);
    localparam WP = W + 1 + C;
    localparam L = {WA{1'b0}} << F;
    reg [W+1:0] e, de;
    reg [W-1:0] med_ant;
    reg [WP-1:0] prod, pt;
    reg [WA-1:0] acc;
    reg [WP+1:0] dfil;
    reg [4:0] fase;
    reg para;

    always @(posedge clk) begin
        if (rst) begin
            e <= 0;
            de <= 0;
            med_ant <= 0;
            prod <= 0;
            pt <= 0;
            acc <= 0;
            dfil <= 0;
            u <= 0;
            fase <= 5'b00000;
            sat <= 0;
            sat_alto <= 0;
            sat_bajo <= 0;
            val <= 0;
        end else begin
            para = (aw && ((sat_alto == 1) && (e > 0)) || ((sat_bajo == 1) && (e < 0)));
            fase[4] <= en & (fase == 5'b00000);
            val <= fase[4];
            if (en && fase == 5'b00000) begin // ciclo 0
                e <= {cons[W], cons} - {med[W+1:0], med};
                de <= {med_ant[W+1:0], med_ant} - {med[W+1:0], med};
                med_ant <= med;
            end
            if (fase[2:0] != 3'b000) begin // ciclos 1 a 3
                prod <= e * kp + de * ki + de * kd;
            end
            if (fase[1]) pt <= prod;
            if (fase[2]) acc <= acc + resize(prod, WA);
            if (fase[3]) dfil <= dfil + shift_right(resize(prod, WP+1) - dfil, FD);
            if (fase[4]) begin // ciclo 5
                reg [WA+2:0] v, vr;
                v = {acc[WA+1:0], acc} + {pt[WA+1:0], pt} + dfil;
                vr = (v >> F) + (1 << (F-1));
                if (!para && aw) begin
                    u <= vr[W-1:0];
                end else if (aw && vr > UMAX) begin
                    u <= UMAX;
                    sat <= 1;
                    sat_alto <= 1;
                    sat_bajo <= 0;
                end else if (aw && vr < -UMAX) begin
                    u <= -UMAX;
                    sat <= 1;
                    sat_alto <= 0;
                    sat_bajo <= 1;
                end else begin
                    u <= vr[W-1:0];
                    sat <= 0;
                    sat_alto <= 0;
                    sat_bajo <= 0;
                end
            end
        end
    end
endmodule
