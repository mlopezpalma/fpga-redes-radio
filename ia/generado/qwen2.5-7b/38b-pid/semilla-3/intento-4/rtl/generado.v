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
    output reg [F-1:0] u,
    output reg sat
);
    localparam WP = W + 1 + C;
    localparam L = UMAX << F;

    reg [WP+1:0] acc;
    reg [F-1:0] dfil;
    reg [W-1:0] med;
    reg [W-1:0] de;
    reg [W-1:0] e;
    reg [W-1:0] pt;
    reg [WP+1:0] inc;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            u <= 0;
            sat <= 0;
            med <= 0;
            de <= 0;
            e <= 0;
            pt <= 0;
            acc <= 0;
            dfil <= 0;
            inc <= 0;
        end else if (en) begin
            // Update error and derivative of error
            e <= cons - med;
            de <= med_ant - med;

            // Compute proportional term
            pt <= {W{1'b0}} + {W-1{e[W-2:0]}} * 16'd15; // Simple multiplication

            // Accumulator and anti-windup
            if (!sat) begin
                acc <= acc + inc;
                sat <= (acc[L+1:UMAX+1] || acc[UMAX:0]);
                if (sat) acc <= {L{1'b0}};
            end else begin
                sat <= 0;
            end

            // Derivative filter
            dfil <= dfil + ((de - dfil) >> FD);

            // Compute integral term with anti-windup
            inc <= e * 16'd15; // Simple multiplication
            if (sat) begin
                acc <= {L{1'b0}};
            end else if (!sat) begin
                acc <= acc + inc;
                sat <= (acc[L+1:UMAX+1] || acc[UMAX:0]);
                if (sat) acc <= {L{1'b0}};
            end

            // Compute output and saturation
            u <= ({F{1'b0}} + pt + acc[F-1:0] + 2**(F-1)) >> F;
            sat <= (u > UMAX || u < -UMAX);
        end else begin
            med_ant <= med; // Keep previous value of med_ant
            e <= 0;
            de <= 0;
            pt <= 0;
            inc <= 0;
        end
    end
endmodule
