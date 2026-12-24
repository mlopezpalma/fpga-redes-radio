module mlp #(
    parameter N0 = 64,
    parameter N1 = 16,
    parameter N2 = 10,
    parameter RF = 8,
    parameter WZ = 21,
    parameter WB = 8,
    parameter WH = 20,
    parameter WD = 5
) (
    input wire clk,
    input wire rst,
    input wire [WD-1:0] x_valido,
    output reg [WZ-1:0] z,
    input wire [N0-1:0][WB-3:0] W1,
    input wire [N0-1:0][WB-4:AP_TRN:0] b1,
    input wire [N1-1:0][WZ-2:0] W2,
    input wire [N1-1:0][WB-5:0] b2,
    output reg x_listo
);

    // Internal signals
    wire [WH-1:0] a1;
    wire [WH-1:0] h;
    wire [WZ-1:0] z_temp;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_listo <= 0;
            z <= 0;
        end else begin
            // Layer 1 computation
            a1 <= {N1{1'b0}}; // Initialize to zero
            for (integer i = 0; i < N0; i = i + 1) begin
                a1 <= a1 + W1[i] * x_valido[i];
            end
            a1 <= a1 + b1 << 4;

            // ReLU activation
            h <= $signed(a1 >> 4);

            // Layer 2 computation
            z_temp <= {N2{1'b0}}; // Initialize to zero
            for (integer j = 0; j < N1; j = j + 1) begin
                z_temp <= z_temp + W2[j] * h[j];
            end
            z_temp <= z_temp + b2 << 5;

            x_listo <= 1;
        end
    end

endmodule
