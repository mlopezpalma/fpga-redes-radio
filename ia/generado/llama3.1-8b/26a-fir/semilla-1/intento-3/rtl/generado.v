module fir_ts(
    input  wire clk,
    input  wire rst,
    input  wire [WX-1:0] x,
    input  wire x_val,
    output reg [WO-1:0] y,
    output reg y_val
);

parameter N = 41;
parameter WX = 16;
parameter WC = 18;
parameter FRAC = 17;
parameter WA = 34;
parameter WO = 16;
parameter SIMETRICO = 1;
parameter COEF = "fir_coef.hex";

reg [WC-1:0] coef [N-1:0];
reg [WA-1:0] sum [ceil(N/2)-1:0]; // Utilizar una constante en lugar de ceil
reg [FRAC-1:0] prod [N-1:0];

initial begin
    $readmemh(COEF, coef);
end

always @(posedge clk) begin
    if (rst) begin
        y <= 0;
        y_val <= 0;
        sum <= 0;
    end else begin
        for (int i = 0; i < N; i++) begin
            prod[i] <= x * coef[i];
        end

        // Avanzar sumas parciales solo cuando hay productos válidos
        if (x_val) begin
            for (int i = ceil(N/2)-1; i >= 0; i--) begin
                sum[i] <= sum[i] + prod[N-1-i];
            end
        end

        // Redondear al más cercano y saturar
        if (y_val) begin
            y <= {WO{sum[ceil(N/2)-1][WA-1:FRAC] >>> FRAC}};
        end
    end
end

always @(posedge clk) begin
    if (rst) begin
        y_val <= 0;
    end else begin
        // Saturar si la suma de los productos es mayor que el máximo o menor que el mínimo
        if ((sum[ceil(N/2)-1] >= (1 << WA-1)) || (sum[ceil(N/2)-1] < -(1 << WA-1))) begin
            y_val <= 0;
        end else begin
            y_val <= 1;
        end
    end
end

assign y = {WO{y}};
assign y_val = y_val;

// Utilizar un bloque de asignación para resolver las variables no resueltas
always @(*) begin
    if (sum[ceil(N/2)-1] >= (1 << WA-1)) begin
        y <= 0;
    end else if (sum[ceil(N/2)-1] < -(1 << WA-1)) begin
        y <= 0;
    end else begin
        y <= {WO{sum[ceil(N/2)-1][WA-1:FRAC] >>> FRAC}};
    end

    if ((sum[ceil(N/2)-1] >= (1 << WA-1)) || (sum[ceil(N/2)-1] < -(1 << WA-1))) begin
        y_val <= 0;
    end else begin
        y_val <= 1;
    end
end

endmodule
