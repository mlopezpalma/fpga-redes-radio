module cfar_so #(
    parameter N=128,
    parameter WP=35,
    parameter H=4,
    parameter G=2,
    parameter FT=8,
    parameter WT=12,
    parameter TQ=87,
    parameter KMIN=1,
    parameter KMAX=63,
    parameter CB=4,
    parameter C=15
) (
    input wire clk,
    input wire rst,
    input wire [CB-1:0] ent_val,
    input wire [C-1:0] ent_k,
    input wire [WP-1:0] ent_pot,
    output reg det_val,
    output reg [C-1:0] det_k,
    output reg det,
    output reg ocu_val,
    output reg [C-1:0] ocu_mask
);
    reg [WT-1:0] sum_izq;
    reg [WT-1:0] sum_der;
    wire [WT-1:0] min_sum = (sum_izq < sum_der) ? sum_izq : sum_der;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            det_val <= 0;
            det_k <= 0;
            det <= 0;
            ocu_val <= 0;
            ocu_mask <= 4'b0000;
        end else begin
            sum_izq <= 0;
            sum_der <= 0;

            for (integer i = 0; i < H; i = i + 1) begin
                if (ent_k == KMIN || ent_k == KMAX) begin
                    ocu_val <= 1;
                    ocu_mask[ent_pot] <= 1;
                end else begin
                    ocu_val <= 0;
                    ocu_mask <= 4'b0000;
                end

                if (ent_k >= KMIN && ent_k < KMAX) begin
                    sum_izq <= sum_izq + ent_val;
                    sum_der <= sum_der + ent_val;
                end

                if ((ent_k - H) > KMIN && (ent_k - H) < KMAX) begin
                    sum_izq <= sum_izq - ent_val;
                end

                if ((ent_k + H) > KMIN && (ent_k + H) < KMAX) begin
                    sum_der <= sum_der - ent_val;
                end
            end

            det_val <= 1;
            det_k <= ent_k;
            det <= (ent_val << FT) > (TQ * 2 * min_sum);
        end
    end
endmodule
