module mlp_hls4ml #(
    parameter BZ = 21,
    localparam W = 8
) (
    input clk,
    input rst,
    input [319:0] x,
    input x_valido,
    output reg x_listo,
    output [10*BZ-1:0] z,
    output reg z_valido
);
    parameter N0 = 64;
    parameter N1 = 16;
    parameter N2 = 10;

    reg [W-1:0] W1[N1*N0-1:0];
    reg [W-1:0] b1[N1-1:0];
    reg [W-1:0] W2[N2*N1-1:0];
    reg [W-1:0] b2[N2-1:0];

    wire [N0*BZ-1:0] a1;
    wire [N1*BZ-1:0] h;
    wire [N2*BZ-1:0] z_temp;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_listo <= 0;
            z_valido <= 0;
            a1 <= 0;
            h <= 0;
            z_temp <= 0;
        end else if (x_valido) begin
            // Cálculo de a1
            for (genvar i = 0; i < N0; i = i + 1) begin : gen_a1
                integer acc = 0;
                for (genvar j = 0; j < BZ; j = j + 1) begin : gen_acc
                    acc += x[j*N0+i] * W1[N1*i+j];
                end
                a1[BZ*i+BZ-1:BZ*i] <= {BZ{acc[W-1:W-1]}} + (b1[i] << BZ);
            end

            // Cálculo de h
            for (genvar i = 0; i < N1; i = i + 1) begin : gen_h
                integer acc = a1[N1*BZ*i+N1*BZ-1:N1*BZ*i];
                if (acc > (2**BZ - 1)) h[BZ*i+BZ-1:BZ*i] <= {BZ{1'b1}};
                else if (acc < 0) h[BZ*i+BZ-1:BZ*i] <= 0;
                else h[BZ*i+BZ-1:BZ*i] <= acc >> BZ;
            end

            // Cálculo de z
            for (genvar i = 0; i < N2; i = i + 1) begin : gen_z
                integer acc = 0;
                for (genvar j = 0; j < N1*BZ; j = j + 1) begin : gen_acc_z
                    acc += h[j] * W2[N2*j+i];
                end
                z_temp[BZ*i+BZ-1:BZ*i] <= {BZ{acc[W-1:W-1]}} + (b2[i] << BZ);
            end

            x_listo <= 1;
            z_valido <= 1;
        end else begin
            x_listo <= 0;
            z_valido <= 0;
        end
    end

endmodule
