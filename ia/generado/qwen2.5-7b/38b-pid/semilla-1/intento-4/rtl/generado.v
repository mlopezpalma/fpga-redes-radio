module PID #(
    parameter W = 16,
    parameter C = 18,
    parameter F = 12,
    parameter FD = 2,
    parameter UMAX = 1000,
    parameter WA = 48
) (
    input wire clk,
    input wire rst,
    input wire en,
    input wire [W-1:0] cons,
    input wire [W-1:0] med_ant,
    output reg [W-1:0] u,
    output reg sat
);
    reg [W-1:0] med, e, de;
    reg [C-1:0] acc;
    reg [F+WA-1:0] dprod, dfil;
    reg [F-1:0] pt;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            med <= 0;
            e <= 0;
            de <= 0;
            acc <= 0;
            dfil <= 0;
            pt <= 0;
            u <= 0;
            sat <= 0;
        end else if (en) begin
            // Update error and derivative of error
            assign e = cons - med_ant;
            assign de = med_ant - med;

            // Calculate proportional term
            assign pt = {W{1'b0}} + $signed({(W+1+C){1'b0}} * e);

            // Accumulator update with anti-windup
            if (sat == 0) begin
                acc <= acc + $signed({WA{1'b0}} * e);
                if ($signed(acc) > UMAX << F) begin
                    acc <= {UMAX << F, WA-1{1'b0}};
                end else if ($signed(acc) < -UMAX << F) begin
                    acc <= {-UMAX << F, WA-1{1'b0}};
                end
            end

            // Derivative filter update
            assign dprod = $signed({F+WA}{1'b0}) * de;
            dfil <= {FD{1'b0}} + (dfil - dfil >> FD);

            // Calculate final output with saturation
            u <= {{W{1'b0}}, pt + acc + dfil} >> F;
            if ($signed(u) > UMAX) begin
                u <= {UMAX, W-1{1'b0}};
            end else if ($signed(u) < -UMAX) begin
                u <= {-UMAX, W-1{1'b0}};
            end

            // Set saturation flag
            sat <= 0;
            if (u == UMAX || u == -UMAX) begin
                sat <= 1;
            end
        end else if (!en && !rst) begin
            med_ant <= med;
            e <= 0;
            de <= 0;
            acc <= 0;
            dfil <= 0;
            pt <= 0;
        end
    end
endmodule
