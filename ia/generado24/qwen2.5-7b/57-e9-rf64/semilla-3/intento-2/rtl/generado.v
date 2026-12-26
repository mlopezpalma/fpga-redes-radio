module mlp_hls4ml #(parameter BZ=21) (
    input wire clk,
    input wire rst,
    input wire [319:0] x,
    input wire x_valido,
    output reg x_listo,
    output reg [10*BZ-1:0] z,
    output reg z_valido
);
    localparam N0 = 64;
    localparam N1 = 16;
    localparam N2 = 10;
    localparam W = 8;
    localparam bits_h = 5;
    localparam desp_b1 = 3;
    localparam desp_b2 = 3;
    localparam desp_h = 4;

    reg [W-1:0] W1 [N1-1:0][N0-1:0];
    reg [W-1:0] b1 [N1-1:0];
    reg [W-1:0] W2 [N2-1:0][N1-1:0];
    reg [W-1:0] b2 [N2-1:0];

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_listo <= 0;
            z_valido <= 0;
            for (integer i = 0; i < N2; i = i + 1) begin
                z[BZ*i +: BZ] <= 0;
            end
        end else if (x_valido) begin
            x_listo <= 1;
            reg [W-1:0] a1 [N1-1:0];
            reg [bits_h-1:0] h [N1-1:0];
            for (integer i = 0; i < N0; i = i + 64) begin
                reg [31:0] x_i [63:0];
                for (integer j = 0; j < 64; j = j + 1) begin
                    x_i[j] <= x[i+j];
                end
                reg [W-1:0] a1_j [N1-1:0];
                for (integer j = 0; j < N1; j = j + 1) begin
                    a1_j[j] <= 0;
                    for (integer k = 0; k < 64; k = k + 1) begin
                        a1_j[j] <= a1_j[j] + W1[j][i+k] * x_i[k];
                    end
                    a1_j[j] <= a1_j[j] + b1[j] << desp_b1;
                    h[j] <= (a1_j[j] >> desp_h) & ((1<<bits_h)-1);
                end
            end
            reg [W-1:0] z_j [N2-1:0];
            for (integer j = 0; j < N2; j = j + 1) begin
                z_j[j] <= 0;
                for (integer k = 0; k < N1; k = k + 1) begin
                    z_j[j] <= z_j[j] + W2[j][k] * h[k];
                end
                z_j[j] <= z_j[j] + b2[j] << desp_b2;
            end
            for (integer j = 0; j < N2; j = j + 1) begin
                z[BZ*j +: BZ] <= {W{z_valido}} ? con_signo(z_j[j], BZ) : 0;
            end
        end else begin
            x_listo <= 0;
        end
    end

    function integer con_signo(input integer v, input integer bits);
        if (v >> (bits - 1)) begin
            return v - (1 << bits);
        end else begin
            return v;
        end
    endfunction: con_signo

endmodule
