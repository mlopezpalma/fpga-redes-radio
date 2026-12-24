module pid(
    input wire clk,
    input wire rst,
    input wire en,
    input wire aw,
    input signed [15:0] cons,
    input signed [15:0] med,
    input signed [31:0] kp,
    input signed [31:0] ki,
    input signed [31:0] kd,
    output reg signed [15:0] u,
    output reg sat,
    output reg val
);
    parameter W = 16;
    parameter C = 18;
    parameter F = 12;
    parameter FD = 2;
    parameter UMAX = 1000;
    parameter WA = 48;

    reg signed [W:0] e, de;
    reg signed [W-1:0] med_ant;
    reg signed [WA+1:0] prod, pt;
    reg signed [WA-1:0] acc;
    reg signed [WA+FD+2:0] dfil;
    reg sat_alto, sat_bajo;
    reg [4:0] fase;

    always @(posedge clk) begin
        if (rst) begin
            e <= 16'b0; de <= 16'b0;
            med_ant <= 16'b0; prod <= {32{1'b0}};
            pt <= {32{1'b0}}; acc <= {48{1'b0}};
            dfil <= {WA+FD+2{1'b0}}; u <= 16'b0; fase <= 5'b0;
            sat <= 1'b0; sat_alto <= 1'b0; sat_bajo <= 1'b0; val <= 1'b0;
        end else begin
            fase[4] <= en & (fase == 5'b00000);
            if (en) begin
                case (fase)
                    5'b00000: begin
                        e <= {cons, 1'b0} - {med, 1'b0};
                        de <= {med_ant, 1'b0} - {med, 1'b0};
                        med_ant <= med;
                    end
                    5'b00001: prod <= (de[31] ? e : {kp, 1'b0}) * (fase[0] ? ki : (fase[1] ? kd : {kd, 1'b0}));
                    5'b00010: acc <= acc + prod;
                    5'b00011: if (aw) begin
                        if ((acc + prod > UMAX) & (fase[4])) acc <= UMAX;
                        else if ((acc + prod < -UMAX) & (fase[4])) acc <= -UMAX;
                        else acc <= acc + prod;
                    end
                    5'b00100: pt <= prod;
                    5'b00101: dfil <= dfil + {prod >> FD};
                    5'b00110: begin
                        reg [WA+1:0] v = acc + pt + dfil;
                        reg [WA+1:0] vr = (v >> F) + 16'd1;
                        if (vr > UMAX) begin
                            u <= UMAX; sat <= 1'b1;
                            sat_alto <= 1'b1; sat_bajo <= 1'b0;
                        end else if (vr < -UMAX) begin
                            u <= -UMAX; sat <= 1'b1;
                            sat_alto <= 1'b0; sat_bajo <= 1'b1;
                        end else begin
                            u <= vr[WA-1:0]; sat <= 1'b0;
                            sat_alto <= 1'b0; sat_bajo <= 1'b0;
                        end
                    end
                endcase
            end
        end
    end
endmodule
