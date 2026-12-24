module cfar #(parameter N=128, parameter WP=35, parameter H=4, parameter G=2, parameter FT=8, parameter WT=12, parameter TQ=87, parameter KMIN=1, parameter KMAX=63, parameter CB=4, parameter C=15) (input clk, input rst, output reg ent_val, output reg [WP-1:0] ent_k, output reg [N-1:0] ent_pot, output reg det_val, output reg [CB*C-1:0] ocu_mask, output reg ocu_val);
    reg [2*H+G-1:0] ref_k;
    reg [N-1:0][FT-1:0] Z;
    reg [N-1:0] Y;
    reg [C-1:0][KMAX-KMIN+1:0] det;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ent_val <= 0;
            ent_k <= 0;
            ent_pot <= 0;
            det_val <= 0;
            ocu_mask <= 0;
            ocu_val <= 0;
            for (int i = 0; i < C; i = i + 1) begin
                for (int j = KMIN; j <= KMAX; j = j + 1) begin
                    det[i][j - KMIN] <= 0;
                end
            end
        end else begin
            if (ent_val) begin
                Y[ent_k] <= ent_pot;
                for (int i = 0; i < 2*H+G; i = i + 1) begin
                    ref_k[i] <= (ent_k - G - H + i) % N;
                end
                for (int i = KMIN; i <= KMAX; i = i + 1) begin
                    Z[i][FT-1:0] <= 0;
                    for (int j = 0; j < 2*H+G; j = j + 1) begin
                        Z[i][FT-1:0] <= Z[i][FT-1:0] + Y[ref_k[j]];
                    end
                end
                det_val <= 0;
                for (int i = KMIN; i <= KMAX; i = i + 1) begin
                    if ((Y[ent_k] << FT) > TQ * Z[i][FT-1:0]) begin
                        det_val <= 1;
                        det[KDIVCB(ent_k)][i - KMIN] <= 1;
                    end
                end
            end else if (ent_val == 0 && ent_pot == 0) begin
                ocu_mask <= 0;
                for (int i = 0; i < C; i = i + 1) begin
                    integer kdivcb_i = KDIVCB(ent_k);
                    ocu_mask[CB*i + CB - 1:CB*i] <= det[i][kdivcb_i - KMIN];
                end
                if (~|ocu_mask) begin
                    ocu_val <= 0;
                end else begin
                    ocu_val <= 1;
                end
            end
        end
    end

    function integer KDIVCB(input integer k);
        return (k - KMIN) / CB + 1;
    endfunction

endmodule
