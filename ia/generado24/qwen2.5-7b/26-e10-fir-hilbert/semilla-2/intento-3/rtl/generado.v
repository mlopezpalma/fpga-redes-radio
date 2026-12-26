module fir_ts #(
    parameter N = 31,
    parameter WX = 16,
    parameter WC = 18,
    parameter FRAC = 17,
    parameter WA = 35,
    parameter WO = 16,
    parameter SIMETRICO = -1
) (
    input wire clk, rst,
    input wire [WX-1:0] x,
    input wire x_val,
    output reg [WO-1:0] y,
    output reg y_val
);
    localparam N2 = (N + 1) >> 1;
    reg [WA-1:0] acc[N];
    reg [WX-1:0] c[N];
    integer k;

    initial begin
        // Leer los coeficientes desde el archivo
        $readmemh("fir_coef.hex", c);
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            y <= 0;
            y_val <= 0;
            for (k = 0; k < N; k = k + 1) begin
                acc[k] <= 0;
            end
        end else if (x_val) begin
            // Actualizar el acumulador con la operación antisimétrica
            for (k = 0; k < N2; k = k + 1) begin
                acc[k] <= c[k] * x - acc[N-1-k];
            end
            y <= {acc[0][(FRAC+WO)-1:WO], 1'b0};
            y_val <= 1;
        end else if (x_val == 0) begin
            // Mantener el estado del acumulador
            for (k = N2; k < N; k = k + 1) begin
                acc[k] <= {acc[k-1][(FRAC+WO)-1:WO], 1'b0};
            end
            y_val <= 0;
        end else if ((x_val == 0) && (y_val == 1)) begin
            // Mantener el valor de salida
            y <= y;
            y_val <= 0;
        end
    end
endmodule
