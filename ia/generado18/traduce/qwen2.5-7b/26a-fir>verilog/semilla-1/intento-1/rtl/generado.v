// FIR en forma transpuesta con coeficientes simétricos (21a), Verilog-2005.
// La misma entidad que rtl/fir_ts.v; los coeficientes se leen con $readmemh.

module fir_ts #(parameter N = 41, parameter WX = 16, parameter WC = 18, parameter FRAC = 17, parameter WA = 34, parameter WO = 16, parameter SIMETRICO = 1, localparam COEF = "fir_coef.hex") (
    input wire clk,
    input wire rst,
    input wire [WX-1:0] x,
    input wire x_val,
    output reg [WO-1:0] y,
    output reg y_val
);

localparam M = (N + 1) / 2 * SIMETRICO + N * (1 - SIMETRICO);
typedef signed [WX+WC-1:0] prod_t [0:M-1];
typedef signed [WA-1:0] suma_t [0:N];

reg [WX-1:0] xr;
prod_t p;
suma_t s = '{default: 0};
reg v1, v2, v3;

initial begin
    $readmemh(COEF, p);
end

always @(posedge clk) begin
    if (rst) begin
        xr <= 0;
        p <= '{default: 0};
        s <= '{default: 0};
        v1 <= 0; v2 <= 0; v3 <= 0; y_val <= 0;
    end else begin
        xr <= x;
        for (int k = 0; k < M; k = k + 1) begin
            p[k] <= xr * p[k];
        end
        for (int k = 0; k < N; k = k + 1) begin
            int j;
            if (k < M) j = k;
            else j = N - 1 - k;
            s[k] <= s[k+1] + p[j][WA-1:0];
        end
        reg r = $signed({{WA{1'b0}}, {s[0][WA-1:0]}});
        r = r >> FRAC + 1;
        if (r > 2**(WO-1) - 1) y <= 2**(WO-1) - 1;
        else if (r < -2**(WO-1)) y <= -2**(WO-1);
        else y <= r[WO-1:0];
        v1 <= x_val;
        v2 <= v1;
        v3 <= v2;
        y_val <= v3;
    end
end

endmodule
