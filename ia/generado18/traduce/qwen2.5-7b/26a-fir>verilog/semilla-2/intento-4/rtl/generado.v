module fir_ts (
    input wire clk,
    input wire rst,
    input wire [15:0] x,
    input wire x_val,
    output reg [15:0] y,
    output reg y_val
);

parameter N = 41;
parameter WX = 16;
parameter WC = 18;
parameter FRAC = 17;
parameter WA = 34;
parameter WO = 16;
parameter SIMETRICO = 1;
localparam M = (N + 1) / 2 * SIMETRICO + N * (1 - SIMETRICO);

// Typedefs
typedef signed [WC-1:0] coef_t;
typedef signed [WX+WC-1:0] prod_t;
typedef signed [WA-1:0] suma_t;

// Coefficients and signals
coef_t C[M-1:0];
suma_t s[N:0];

reg [15:0] xr, p[M-1:0], r;
wire v1, v2, v3;

initial begin
    // Read coefficients from file
    $readmemh("fir_coef.hex", C);
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        s <= 16'd0;
        p <= 16'd0;
        xr <= 16'd0;
        r <= 35'd0;
        v1, v2, v3 <= 1'b0;
    end else begin
        xr <= x;

        for (integer k = 0; k < M; k = k + 1) begin
            p[k] <= {p[k][WX+WC-2:0], xr} >> (WC - 1);
        end

        for (integer k = 0; k < N; k = k + 1) begin
            integer j;
            if (k < M)
                j = k;
            else
                j = N - 1 - k;

            s[k] <= (s[k+1] + p[j]) >> (WA - WC);
        end

        r <= {r[34:0], s[0]} >> FRAC;

        v1 <= x_val;
        v2 <= v1;
        v3 <= v2;
    end
end

always @(posedge clk or posedge rst) begin
    if (rst)
        y <= 16'd0;
    else if (v3)
        casez ({r[WO:WO], r[WO-1:0]})
            2'b11: y <= 16'h7FFF;
            2'b01: y <= -16'h8000;
            default: y <= r[WO-1:0];
        endcase
end

assign y_val = v3;

endmodule
