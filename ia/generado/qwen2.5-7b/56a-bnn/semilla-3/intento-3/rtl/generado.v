module bnn #(parameter N0=784, parameter N1=128, parameter N2=10, parameter S=16, parameter P=8, parameter BT=10) (
    input clk,
    input rst,
    input [S-1:0] ent_dato,
    output reg val_sal,
    output reg [BT-1:0] clase,
    output reg [31:0] punt
);

    // Parámetros constantes para la capa 1 y capa 2
    parameter Q1 = -(-N1 // P);
    parameter C1 = -(-N0 // S);
    parameter Q2 = -(-N2 // P);
    parameter C2 = -(-N1 // S);

    // Variables de estado
    reg [N0/S-1:0] h;
    reg [N2-1:0] z;
    reg [Q1-1:0] q1_idx, q1_cnt;
    reg [Q2-1:0] q2_idx, q2_cnt;
    reg [C1-1:0] c1_idx, c1_cnt;
    reg [C2-1:0] c2_idx, c2_cnt;
    reg [N1/S-1:0] t;

    // Módulo para popcount
    wire [P-1:0] popcount_out;
    popcount #(.S(S), .BT(BT)) u_popcount (
        .clk(clk),
        .rst(rst),
        .x(ent_dato),
        .popcount(popcount_out)
    );

    // Módulo para la capa 1
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            h <= '0;
            q1_cnt <= 0;
            c1_idx <= 0;
            c1_cnt <= 0;
        end else begin
            if (q1_cnt == Q1-1 && c1_cnt == C1-1) begin
                if (popcount_out >= t[c1_idx*P+c1_cnt]) begin
                    h[q1_idx*P+c1_idx] = 1;
                end else begin
                    h[q1_idx*P+c1_idx] = 0;
                end
            end

            c1_cnt <= c1_cnt + 1;
            if (c1_cnt == C1-1) begin
                q1_cnt <= q1_cnt + 1;
                c1_cnt <= 0;
            end

            if (q1_cnt == Q1-1 && c1_cnt == C1-1) begin
                q1_idx <= q1_idx + 1;
                q1_cnt <= 0;
            end
        end
    end

    // Módulo para la capa 2
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            z <= '0;
            q2_cnt <= 0;
            c2_idx <= 0;
            c2_cnt <= 0;
        end else begin
            if (q2_cnt == Q2-1 && c2_cnt == C2-1) begin
                z[q2_idx*P+c2_idx] = popcount_out;
            end

            c2_cnt <= c2_cnt + 1;
            if (c2_cnt == C2-1) begin
                q2_cnt <= q2_cnt + 1;
                c2_cnt <= 0;
            end

            if (q2_cnt == Q2-1 && c2_cnt == C2-1) begin
                q2_idx <= q2_idx + 1;
                q2_cnt <= 0;
            end
        end
    end

    // Módulo para argmax
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            val_sal <= 0;
            clase <= 0;
            punt <= 0;
        end else begin
            if (q2_idx == Q2-1 && q2_cnt == C2-1) begin
                int max_val = -1, max_idx = -1;
                for (int i = 0; i < N2; i++) begin
                    if (z[i] > max_val) begin
                        max_val = z[i];
                        max_idx = i;
                    end
                end
                clase <= max_idx;
                punt <= z[max_idx];
                val_sal <= 1;
            end
        end
    end

endmodule
