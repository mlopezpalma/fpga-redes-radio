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
    input wire [WP-1:0] ent_pot,
    input wire [log2(N)-1:0] ent_k,
    output reg ocu_val,
    output reg [C*CB-1:0] ocu_mask
);

    reg [N-1:0][WT-1:0] mem_ent;
    reg [KMAX-KMIN+1:0] det;
    
    always @(posedge clk) begin
        if (rst) begin
            ocu_val <= 0;
            for (int i = 0; i < C; i = i + 1) begin
                ocu_mask[(C-i-1)*CB+{i{1'b0}}] <= 0;
            end
        end else if (ent_val) begin
            mem_ent[ent_k] <= ent_pot;
            for (int k = KMIN; k <= KMAX; k = k + 1) begin
                int z = 0;
                for (int i = -H; i <= H; i = i + 1) begin
                    if ((k+i) >= 0 && (k+i) < N) begin
                        z += mem_ent[(k+i)%N];
                    end else if ((k+i) == N) begin
                        z += mem_ent[0];
                    end else if ((k+i) == -1) begin
                        z += mem_ent[N-1];
                    end
                end
                det[k-KMIN] <= (mem_ent[ent_k] >> FT) > (TQ * z);
            end
            ocu_val <= 1;
            for (int c = C; c > 0; c = c - 1) begin
                int k = CB*(c-1)+{CB{ent_k}};
                ocu_mask[(C-c)*CB+{c{1'b0}}] <= det[k-KMIN] | det[k-KMIN+1] | det[k-KMIN+2];
            end
        end else begin
            ocu_val <= 0;
        end
    end

endmodule
