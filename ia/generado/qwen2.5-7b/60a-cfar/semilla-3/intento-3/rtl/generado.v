module cfar #(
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
    input wire ent_val,
    input wire [N-1:0] ent_k,
    input wire [WP-1:0] ent_pot,
    output reg det_val,
    output reg [CB*C-1:0] det_k,
    output reg ocu_val,
    output reg [WT-1:0] ocu_mask
);

    reg [N-1:0] mem_ent_val;
    reg [N-1:0] mem_ent_k;
    reg [WP-1:0] mem_ent_pot;

    integer i, k, m, det_idx;
    reg [FT+WP-1:0] Y;
    reg [2*H*N-1:0] Z;
    reg [CB*C-1:0] mask;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            det_val <= 0;
            det_k <= 0;
            ocu_val <= 0;
            for (i = 0; i < N; i = i + 1) begin
                mem_ent_val[i] <= 0;
                mem_ent_k[i] <= 0;
                mem_ent_pot[i] <= 0;
            end
        end else if (ent_val) begin
            mem_ent_val[ent_k] <= ent_val;
            mem_ent_k[ent_k] <= ent_k;
            mem_ent_pot[ent_k] <= ent_pot;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst || !ent_val) begin
            ocu_val <= 0;
            det_val <= 0;
            for (i = KMIN; i <= KMAX; i = i + 1) begin
                Y <= mem_ent_pot[i];
                Z <= 0;
                for (m = i - G - H; m < N; m = m + 1) begin
                    if ((m >= i - G && m < i + G + H) || (m >= 0 && m < N)) begin
                        Z <= Z + mem_ent_pot[m];
                    end
                end

                if ((2**FT * Y) > TQ * Z) begin
                    det_val <= 1;
                    det_k <= i;
                    mask[CB*(i - KMIN)] <= 1;
                    mask[CB*(i - KMIN) + 1] <= 1;
                    mask[CB*(i - KMIN) + 2] <= 1;
                end
            end
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ocu_val <= 0;
            ocu_mask <= 0;
        end else begin
            ocu_val <= |mask;
            ocu_mask <= {mask[CB*C-1:CB*(C-1)], mask[CB*(C-2):CB*(C-3)], mask[CB*(C-3):CB*(C-4)]};
        end
    end

endmodule
