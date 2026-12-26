module gardner_lineal #(parameter W=12, parameter F=16, parameter MU=12, parameter GP=11, parameter GI=18) (
    input wire clk,
    input wire rst,
    input wire signed [W-1:0] ent,
    output reg signed [W+3:0] sal,
    output reg sal_val,
    output reg signed [31:0] err,
    input wire [F-1:0] paso
);
    reg signed [2*W-1:0] x_m, x_mp1;
    reg signed [31:0] e, sum_e;
    reg [MU-1:0] mu;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_m <= 0;
            x_mp1 <= 0;
            sal_val <= 0;
            e <= 0;
            sum_e <= 0;
            mu <= 0;
        end else begin
            x_m <= ent;
            x_mp1 <= {x_m[W-2:0], ent[W-1]};
            e <= x_mp1 - x_m;

            // Update sal_val and mu only when the phase is at GP
            if (paso[GP] && !sal_val) begin
                sum_e <= sum_e + e;
                mu <= sum_e >> GI;
                sal_val <= 1;
            end else if (!paso[F-1]) begin
                sal_val <= 0;
            end

            // Interpolator calculation
            sal <= x_m + (mu * e);
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) err <= 0;
        else err <= e;
    end
endmodule
