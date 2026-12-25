module fir_sis #(parameter N = 21,
                 WX = 16,
                 WC = 18,
                 FRAC = 17,
                 WA = 34,
                 WO = 16,
                 COEF_FILE = "fir_coef.hex")
(
    input clk,
    input rst,
    input signed [WX-1:0] x,
    input x_val,
    output reg signed [WO-1:0] y,
    output y_val
);

reg signed [WA-1:0] linea[N];
reg signed [FRAC-1:0] acc;
reg [WC-1:0] coef;

initial begin
    $readmemh(COEF_FILE, coef);
end

always @(posedge clk) begin
    if (rst) begin
        for (int i = 0; i < N; i++) begin
            linea[i] <= 'b0;
        end
        acc <= 'b0;
        y_val <= 'b0;
    end else if (x_val) begin
        linea[0] <= x;
        for (int i = 1; i < N; i++) begin
            linea[i] <= linea[i-1];
        end
        acc <= coef[WC-1:WC-N]*linea[N-1] + {coef[WC-N-2], acc};
        y <= (acc + {(1 << FRAC), 'b0}) >>> FRAC;
    end
end

assign y_val = x_val;

endmodule
