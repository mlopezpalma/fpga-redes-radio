module mlp_hls4ml #(parameter BZ=17) (
    input wire clk,
    input wire rst,
    input wire [319:0] x,
    input wire x_valido,
    output reg x_listo,
    output reg [169:0] z,
    output reg z_valido
);
timescale 1ns / 1ps

localparam W = 6;
localparam NF = (1 << W) - 1; // Máximo valor para un entero de 6 bits
localparam N0 = 64;
localparam N1 = 16;
localparam N2 = 10;
localparam BF = 5;

reg [W-1:0] desp_b1, desp_b2, desp_h;
integer bits_h;
real W1[N0][N1], b1[N1], W2[N1][N2], b2[N2];
integer a1[N0], h[N1], z2[N2];

initial begin
    // Carga de pesos desde un archivo JSON (simulación)
    $readmemb("pesos.json", W1, N0*N1);
    $readmemb("b1.txt", b1, N1);
    $readmemh("pesos2.json", W2, N1*N2);
    $readmemb("b2.txt", b2, N2);
    desp_b1 = 3;
    desp_b2 = 3;
    bits_h = 8;
end

reg [W-1:0] acc1[N0], acc2[N1];
integer k;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        x_listo <= 0;
        z_valido <= 0;
        for (k = 0; k < N0; k = k + 1)
            acc1[k] <= 0;
        for (k = 0; k < N1; k = k + 1)
            acc2[k] <= 0;
    end else if (x_valido) begin
        x_listo <= 1;
        for (integer i = 0; i < N0; i = i + 1) begin
            a1[i] = 0;
            for (integer j = 0; j < N2; j = j + 1) begin
                a1[i] = a1[i] + W1[i][j] * x[5*i+j];
            end
            a1[i] = a1[i] + b1[i] << desp_b1;
        end
        for (integer i = 0; i < N1; i = i + 1) begin
            h[i] = a1[i] >> desp_h;
            h[i] = max(0, min(h[i], NF));
            acc2[i] = 0;
            for (integer j = 0; j < N2; j = j + 1) begin
                acc2[i] = acc2[i] + W2[i][j] * h[j];
            end
            acc2[i] = acc2[i] + b2[i] << desp_b2;
        end
    end else if (~x_valido) begin
        x_listo <= 0;
        for (k = 0; k < N1; k = k + 1)
            z[k*BF+BF-1:k*BF] <= acc2[k];
        z_valido <= 1;
    end
end

function integer max(integer a, integer b);
    return a > b ? a : b;
endfunction

function integer min(integer a, integer b);
    return a < b ? a : b;
endfunction

endmodule
