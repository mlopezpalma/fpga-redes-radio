module mlp_layer #(
    parameter int N = 64,
    parameter int M = 16,
    parameter int K = 10,
    parameter bit [7:0] W1[N-1:0][M-1:0],
    parameter bit [2:0] b1[M-1:0],
    parameter bit [8:3] W2[K-1:0][M-1:0],
    parameter bit [6:3] b2[K-1:0]
) (
    input wire clk,
    input wire rst_n,
    input wire [4:0] x[N-1:0],
    output reg [7:0] a1[M-1:0],
    output reg [7:0] h[M-1:0],
    output reg [9:0] z[K-1:0]
);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            a1 <= {M{8'b0}};
            h <= {M{8'b0}};
            z <= {K{10'b0}};
        end else begin
            // Layer 1: Linear + ReLU
            for (genvar i = 0; i < M; i = i + 1) begin : gen_a1
                a1[i] <= $signed({x[63:54], x[52:48], x[47:40], x[39:32], x[31:24], x[23:16], x[15:8], x[7:0]}) * $signed(W1[i][N-1:0]) + $signed({b1[i] << 3});
            end
            for (genvar i = 0; i < M; i = i + 1) begin : gen_h
                h[i] <= a1[i] >> 3;
            end

            // Layer 2: Linear
            for (genvar j = 0; j < K; j = j + 1) begin : gen_z
                z[j] <= $signed(h[M-1:0]) * $signed(W2[j][M-1:0]) + $signed({b2[j] << 3});
            end
        end
    end

endmodule

module mlp_top (
    input wire clk,
    input wire rst_n,
    input wire [4:0] x[N-1:0],
    output reg [9:0] y[K-1:0]
);

    parameter int N = 64;
    parameter int M = 16;
    parameter int K = 10;

    localparam bit [7:0] W1[N-1:0][M-1:0] = '{
        // Insertar pesos W1 aquí
    };
    localparam bit [2:0] b1[M-1:0] = '{
        // Insertar sesgos b1 aquí
    };
    localparam bit [8:3] W2[K-1:0][M-1:0] = '{
        // Insertar pesos W2 aquí
    };
    localparam bit [6:3] b2[K-1:0] = '{
        // Insertar sesgos b2 aquí
    };

    reg [7:0] a1[M-1:0];
    reg [7:0] h[M-1:0];
    reg [9:0] z[K-1:0];

    mlp_layer #(
        .N(N),
        .M(M),
        .K(K),
        .W1(W1),
        .b1(b1),
        .W2(W2),
        .b2(b2)
    ) layer (
        .clk(clk),
        .rst_n(rst_n),
        .x(x),
        .a1(a1),
        .h(h),
        .z(z)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            y <= {K{10'b0}};
        end else begin
            // Softmax implementation (simplified for this example)
            reg [9:0] max_z;
            assign max_z = z[9] > z[8] ? z[9] : z[8];
            if (z[7] > max_z) max_z = z[7];
            if (z[6] > max_z) max_z = z[6];
            if (z[5] > max_z) max_z = z[5];
            if (z[4] > max_z) max_z = z[4];
            if (z[3] > max_z) max_z = z[3];
            if (z[2] > max_z) max_z = z[2];
            if (z[1] > max_z) max_z = z[1];
            if (z[0] > max_z) max_z = z[0];

            for (genvar i = 0; i < K; i = i + 1) begin
                y[i] <= (z[i] == max_z) ? 1 : 0;
            end
        end
    end

endmodule
