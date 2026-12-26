module fir_ts #(
    parameter N = 31,
    parameter WX = 16,
    parameter WC = 18,
    parameter FRAC = 17,
    parameter WA = 35,
    parameter WO = 16,
    parameter SIMETRICO = -1,
    parameter COEF = "fir_coef.hex"
) (
    input wire clk, rst,
    input wire [WX-1:0] x,
    input wire x_val,
    output reg [WO-1:0] y,
    output reg y_val
);
    localparam N2 = (N >> 1);
    reg [WA-1:0] acc[N];
    reg [FRAC-1:0] linea[N+1];
    integer k;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            y <= 0;
            y_val <= 0;
            for (k = 0; k < N; k = k + 1) begin
                acc[k] <= 0;
                linea[k+1] <= 0;
            end
        end else if (x_val) begin
            for (k = 0; k < N2; k = k + 1) begin
                linea[k] <= x * COEF[k];
                linea[N-1-k] <= -x * COEF[N-1-k];
            end
            for (k = N2; k < N; k = k + 1) begin
                linea[k] <= 0;
                linea[N-1-k] <= 0;
            end
        end else if (~y_val && k < N - 1) begin
            y_val <= 1;
            for (k = 0; k < N; k = k + 1) begin
                acc[k] <= acc[k] + ((linea[k+1] >> FRAC) - (acc[k] >> FRAC));
            end
        end else if (~y_val && k == N - 1) begin
            y <= acc[25] >> (FRAC - WO);
            for (k = 0; k < N; k = k + 1) begin
                linea[k+1] <= linea[k];
            end
            y_val <= 0;
        end else if (~y_val && k == N) begin
            // Mantener la lógica para el próximo ciclo
            for (k = 0; k < N - 1; k = k + 1) begin
                linea[k+1] <= linea[k];
            end
        end
    end
endmodule
