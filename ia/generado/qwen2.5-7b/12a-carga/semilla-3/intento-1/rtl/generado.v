module carga #(
    parameter K=4,
    parameter W=16,
    parameter POLY=16'hB400,
    parameter CICLOS=300
) (
    input wire clk, rst,
    output reg [W-1:0] firma,
    output reg fin
);
    reg [31:0] cuenta;
    reg [W-1:0] a[K];
    reg [W-1:0] x[K];

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (integer i = 0; i < K; i = i + 1) begin
                a[i] <= 0;
                x[i] <= 0;
            end
            cuenta <= 0;
            fin <= 0;
        end else if (cuenta == CICLOS - 1) begin
            for (integer i = 0; i < K; i = i + 1) begin
                a[i] <= a[i] + (a[(i+1)%K] ^ {W{a[(i+1)%K][W-2:0]}});
            end
            x[0] <= 0;
            for (integer i = 1; i < K; i = i + 1) begin
                x[i] <= x[i-1];
            end
            fin <= 1;
        end else if (cuenta != CICLOS) begin
            for (integer i = 0; i < K; i = i + 1) begin
                a[i] <= a[i] + (a[(i+1)%K] ^ {W{a[(i+1)%K][W-2:0]}});
                x[i] <= x[(i+1)%K] ^ a[i];
            end
            if ((cuenta == 0) || (cuenta != CICLOS)) begin
                for (integer i = 0; i < K; i = i + 1) begin
                    reg [W-1:0] l = x[(i+1)%K];
                    integer j;
                    for (j = W-1; j > 0; j = j - 1) begin
                        if (l[j]) begin
                            l[j-1:j] <= {l[j-2], ^{W{1'b1}}};
                        end else begin
                            l[j-1:j] <= {l[j-2], l[j]};
                        end
                    end
                    a[(i+1)%K] <= a[(i+1)%K] + (l ^ x[i]);
                end
            end
        end
    end

endmodule
