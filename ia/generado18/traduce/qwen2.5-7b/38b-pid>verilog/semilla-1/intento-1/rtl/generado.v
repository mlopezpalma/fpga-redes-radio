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
    localparam W = 16;
    localparam C = 18;
    localparam F = 12;
    localparam FD = 2;
    localparam UMAX = 1000;
    localparam WA = 48;

    reg signed [W+1:0] e, de;
    reg signed [W-1:0] med_ant;
    reg signed [WP-1:0] prod, pt;
    reg signed [WA-1:0] acc;
    reg signed [WP+1:0] dfil;
    reg sat_alto, sat_bajo;
    reg [4:0] fase;

    parameter WP = W + 1 + C;
    parameter L = {WA{1'b0}} << F;
    always @(posedge clk) begin
        if (rst) begin
            e <= 16'h0000; de <= 16'h0000;
            med_ant <= 16'h0000; prod <= 32'h00000000;
            pt <= 32'h00000000; acc <= 48'h00000000;
            dfil <= 33'h0000000000; u <= 16'h0000; fase <= 5'b00000;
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
                    5'b00010: acc <= acc + resize(prod, WA);
                    5'b00011: if (aw) begin
                        if ((acc + prod > L) & (fase[4])) acc <= L;
                        else if ((acc + prod < -L) & (fase[4])) acc <= -L;
                        else acc <= acc + prod;
                    end
                    5'b00100: pt <= prod;
                    5'b00101: dfil <= dfil + {resize(prod, WP+1) >> FD};
                    5'b00110: begin
                        reg [WA+1:0] v = {acc[47:32], acc[15:0]} + {pt[48:32], pt[15:0]} + dfil;
                        reg [WA+1:0] vr = (v >> F) + 16'h0001;
                        if (vr > UMAX) begin
                            u <= UMAX; sat <= 1'b1;
                            sat_alto <= 1'b1; sat_bajo <= 1'b0;
                        end else if (vr < -UMAX) begin
                            u <= -UMAX; sat <= 1'b1;
                            sat_alto <= 1'b0; sat_bajo <= 1'b1;
                        end else begin
                            u <= vr[15:0]; sat <= 1'b0;
                            sat_alto <= 1'b0; sat_bajo <= 1'b0;
                        end
                    end
                endcase
            end
        end
    end
endmodule
