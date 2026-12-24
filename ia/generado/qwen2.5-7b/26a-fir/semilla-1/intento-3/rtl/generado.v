module fir_ts#(
    parameter N=41,
    parameter WX=16,
    parameter WC=18,
    parameter FRAC=17,
    parameter WA=34,
    parameter WO=16,
    parameter SIMETRICO=1,
    parameter COEF="fir_coef.hex"
)(
    input clk,
    input rst,
    input [WX-1:0] x,
    input x_val,
    output reg [WO-1:0] y,
    output reg y_val
);

localparam K = (N+1)/2;

reg [WA-1:0] acc [K-1:0];
reg [WC-1:0] coef [N-1:0];
reg [WA-1:0] prod_reg [K-1:0];
reg [WA-1:0] sum_reg [K-1:0];
reg [WO+FRAC-1:0] y_reg;
reg valid;

initial begin
    $readmemh(COEF, coef);
end

always @(posedge clk) begin
    if (rst) begin
        for (integer i = 0; i < K; i = i + 1) begin
            acc[i] <= {WA{1'b0}};
        end
        sum_reg <= {K{WA'd(0)}};
        prod_reg <= {K{WA'd(0)}};
        valid <= 1'b0;
    end else if (x_val) begin
        for (integer i = 0; i < K; i = i + 1) begin
            acc[i] <= sum_reg[i];
        end
        prod_reg[0] <= x * coef[N-1];
        valid <= 1'b1;
    end else if (valid) begin
        for (integer i = 0; i < K; i = i + 1) begin
            sum_reg[i] <= acc[i] + prod_reg[K-i-1];
        end
        y_reg <= $signed(sum_reg[0]) >>> FRAC;
        valid <= 1'b0;
    end
end

always @(posedge clk) begin
    if (valid) begin
        for (integer i = 0; i < K; i = i + 1) begin
            acc[i] <= sum_reg[K-i-1];
        end
    end
end

assign y = $signed(y_reg[WO-1:0]);
assign y_val = valid;

endmodule
