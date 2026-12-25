module fir_sis #(
    parameter N=21,
    parameter WX=16,
    parameter WC=18,
    parameter FRAC=17,
    parameter WA=34,
    parameter WO=16,
    localparam int COEF_SIZE = WC,
    localparam int COEF_MEM_SIZE = (N + 1) * COEF_SIZE
) (
    input wire clk, rst,
    input wire [WX-1:0] x,
    input wire x_val,
    output reg [WO-1:0] y,
    output reg y_val
);
localparam int COEF_SIZE = WC;
logic [WA-1:0] coef [N];
integer i;

initial begin
    $readmemh("fir_coef.hex", coef);
end

reg [WX-1:0] x_reg [N+2];
reg [WO-1:0] y_reg;
reg y_val_reg;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        for (i = 0; i < N + 3; i = i + 1) begin
            x_reg[i] <= 16'b0;
        end
        y_reg <= 0;
        y_val_reg <= 0;
    end else if (x_val) begin
        for (i = 0; i < N + 2; i = i + 1) begin
            x_reg[i] <= x;
        end
        reg [WA-1:0] acc;
        acc = 0;
        for (i = 0; i < N; i = i + 1) begin
            acc += x_reg[i+2] * coef[i];
        end
        y_reg <= {acc[FRAC+:WO], FRAC{1'b0}} >> FRAC;
        y_val_reg <= 1;
    end else begin
        y_val_reg <= 0;
    end
end

always @(posedge clk) begin
    y <= y_reg;
    y_val <= y_val_reg;
end
endmodule
