module carga_dsp #(parameter K=4, parameter W=16, parameter POLY=16'hB400, parameter CICLOS=300) (
    input wire clk,
    input wire rst,
    output reg [W-1:0] firma,
    output reg fin
);

reg [K*W-1:0] a;
reg [W-1:0] l_vecina [K-1:0];
reg [W-1:0] x [K-1:0];

integer cuenta = 0;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        for (integer i = 0; i < K; i = i + 1) begin
            l_vecina[i] <= i + 1;
        end
        a <= '{K{0}};
        x <= '{K{0}};
        fin <= 0;
        firma <= 0;
        cuenta <= 0;
    end else begin
        if (cuenta != CICLOS) begin
            for (integer i = 0; i < K; i = i + 1) begin
                l_vecina[i] <= l_vecina[i] >> 1 ^ {l_vecina[i][W-2:0], !!(l_vecina[i] & 1) && POLY};
            end
            for (integer i = 0; i < K; i = i + 1) begin
                a[i*W+:W] <= a[i*W+:W] + l_vecina[i] * l_vecina[(i+1)%K];
            end
            for (integer i = 0; i < K; i = i + 1) begin
                x[i] <= (i > 0 ? x[i-1] : 0) ^ a[i*W+:W][W-1:0];
            end
        end else begin
            fin <= 1;
        end
        if (cuenta != CICLOS) begin
            firma <= x[K-1];
            cuenta <= cuenta + 1;
        end
    end
end

endmodule
