module fir_ts #(
    parameter N = 41,
    parameter WX = 16,
    parameter WC = 18,
    parameter FRAC = 17,
    parameter WA = 34,
    parameter WO = 16,
    localparam WPRD = WC + FRAC - 1
) (
    input clk,
    input rst,
    input [WX-1:0] x,
    input x_val,
    output reg [WO-1:0] y,
    output reg y_val
);

localparam K_MAX = (N >> 1);
reg [WPRD-1:0] products[K_MAX];
reg [WA-1:0] partial_sums[N];
wire signed [WPRD-1:0] rounded_diff;
reg [WO-1:0] rounded_sum;

initial begin
    $readmemh("fir_coef.hex", products);
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        y <= 0;
        y_val <= 0;
        for (int i = 0; i < N; i = i + 1) partial_sums[i] <= 0;
    end else begin
        if (x_val) begin
            for (int k = 0; k < K_MAX; k = k + 1) begin
                partial_sums[k] <= partial_sums[k] + products[k] * x;
                partial_sums[N-1-k] <= partial_sums[N-1-k] + products[k] * x;
            end
        end
        
        rounded_sum <= (partial_sums[0] >> FRAC) + 1; // +2^(FRAC-1)
        
        for (int i = 1; i < N; i = i + 1) begin
            // Calculate the difference and update rounded_sum accordingly
            if (signed'(partial_sums[i]) - signed'(rounded_sum) > 2**(FRAC-1)) begin
                rounded_sum <= rounded_sum + 2**FRAC;
            end else if (signed'(partial_sums[i]) - signed'(rounded_sum) < -2**(FRAC-1)) begin
                rounded_sum <= rounded_sum - 2**FRAC;
            end
        end
        
        y_val <= 1;
        y <= rounded_sum[WO-1:0];
    end
end

endmodule
