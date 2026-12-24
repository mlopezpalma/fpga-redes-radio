module mlp #(parameter N0=784, parameter N1=32, parameter N2=10, parameter P=8, parameter WA=32) (
    input wire clk,
    input wire reset,
    input wire [96:0] img_in,
    output reg [N1-1:0] out
);
localparam S1 = 8;
reg [P-1:0] acc [0:N1-1];
reg [WA-1:0] w1 [0:N1*P-1], b1 [0:N1-1];

integer k, j;

always @(posedge clk) begin
    if (reset) begin
        out <= 0;
        for (int i = 0; i < N1; i++) acc[i] <= 0;
    end else if (img_in[96]) begin
        // Layer 1: Process pixel data and weights
        integer j_max;
        j_max = N0 - 1;
        for (k = 0; k < P; k++) begin
            for (j = 0; j <= j_max; j++) begin
                acc[j/P] <= acc[j/P] + img_in[(j*8+7):(j*8)] * w1[k*N0+j];
            end
        end
        for (k = 0; k < P; k++) begin
            acc[k*N0] <= acc[k*N0] + b1[k];
        end

        // Apply saturation function and shift right
        integer i_max;
        i_max = N1 - 2;
        for (i = 0; i <= i_max; i++) begin
            acc[i] <= {acc[i][WA-2:S1], 2'b0};
        end

        if (img_in[95]) begin
            int max_h, argmax;
            reg [7:0] h [0:N1-1];
            for (i = 0; i < N1; i++) h[i] <= acc[i][WA-1:S1];
            for (i = 0; i < N1; i++) begin
                if (h[i] > max_h) begin
                    max_h <= h[i];
                    argmax <= i;
                end
            end
            out <= {argmax, 9'b0};
        end
    end
end
endmodule
