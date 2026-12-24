module bnn #(parameter N0=784, N1=128, N2=10, S=16, P=8, BT=10) (
    input clk,
    input rst,
    input [9:0] ent_val,
    input [511:0] ent_dato,
    output reg val_sal,
    output reg [3:0] clase,
    output reg [7:0] punt
);
    // Neuronas y pesos
    reg [BT-1:0] h [N1-1:0];
    reg [BT-1:0] t [Q1*P-1:0];  // Q1 = -(-N1 // P) = ceil(N1 / P)
    reg [BT-1:0] z [N2-1:0];
    reg [S-1:0] c [N0-1:0];
    reg [N0/S-1:0] dir;
    wire [P-1:0] v1 [Q1-1:0];
    wire [P-1:0] pri1 [Q1-1:0];
    wire [P-1:0] ult1 [Q1-1:0];
    reg [N2/S-1:0] v2;
    reg [N2-1:0] val_sal_int;

    // XNOR y popcount
    for (genvar k = 0; k < P; k++) begin : gen_xnor
        xnor #(.BT(BT)) u_xnor (
            .clk(clk),
            .x(c[dir * S + {S-1:k}]),
            .y(w[k * N0/S + dir * S + {S-1:k}]),
            .z(v1[k])
        );
    end

    for (genvar j = 0; j < Q1; j++) begin : gen_popcount
        popcount #(.BT(BT)) u_popcount (
            .clk(clk),
            .x(v1[j*P]),
            .y(t[j*P + {P-1:k}])
        );
    end

    // Capa 1: XNOR, umbral y sumatoria
    for (genvar i = 0; i < N0/S; i++) begin : gen_h
        always @(posedge clk) begin
            if (!rst) begin
                c[i * S + {S-1:k}] <= 0;
            end else if (ent_val == 9'hA) begin
                c[i * S + {S-1:k}] <= ent_dato[S * k + S - 1 : S * k];
            end
        end
    end

    for (genvar j = 0; j < N1; j++) begin : gen_hj
        always @(posedge clk) begin
            if (!rst) begin
                h[j] <= 0;
            end else if (dir == j / P) begin
                h[j] <= t[dir * P + j % P] >= popcount(v1[(j/P)*P], v1[(j/P)*P+{P-1:k}]);
            end
        end
    end

    // Capa 2: XNOR, sumatoria y argmax
    for (genvar i = 0; i < N1/S; i++) begin : gen_zk
        always @(posedge clk) begin
            if (!rst) begin
                z[i * S + {S-1:k}] <= 0;
            end else if (dir == i / P) begin
                z[i * S + {S-1:k}] <= h[(i/P)*P + k] ^ v2[i*P+k];
            end
        end
    end

    // Sumatoria final y argmax
    always @(posedge clk) begin
        if (!rst) begin
            val_sal_int <= 0;
            clase <= 0;
            punt <= 0;
        end else if (dir == Q1 * P - 1) begin
            for (genvar i = 0; i < N2; i++) begin : gen_zmax
                if (z[i] > z[val_sal_int]) begin
                    val_sal_int <= i;
                    punt <= z[i];
                end else if (z[i] == z[val_sal_int]) begin
                    if (i < val_sal_int) begin
                        val_sal_int <= i;
                        punt <= z[i];
                    end
                end
            end
        end
    end

    // Listo y salida de valor
    always @(posedge clk) begin
        if (!rst) begin
            val_sal <= 0;
        end else if (dir == Q1 * P - 1 && val_sal_int != 0) begin
            val_sal <= 1;
            clase <= val_sal_int;
        end
    end

endmodule

module xnor #(parameter BT=10) (
    input clk,
    input [BT-1:0] x,
    input [BT-1:0] y,
    output reg [BT-1:0] z
);
    always @(posedge clk) begin
        if (x == 1 && y == 1 || x == 0 && y == 0) begin
            z <= BT;
        end else begin
            z <= 0;
        end
    end
endmodule

module popcount #(parameter BT=10) (
    input clk,
    input [BT-1:0] x,
    output reg [BT-1:0] y
);
    always @(posedge clk) begin
        if (x == 10'd10) begin
            y <= 10;
        end else begin
            y <= 0;
        end
    end
endmodule
