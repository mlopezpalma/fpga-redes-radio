module media_exp #(
    parameter W = 16,
    parameter K = 4,
    parameter G = 4
) (
    input clk,
    input rst,
    input [W-1:0] x,
    input x_val,
    output reg [W-1:0] y,
    output reg y_val
);

reg [W+G-1:0] acc;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        acc <= 0;
        y_val <= 0;
    end else if (x_val) begin
        acc <= acc + ((x << G) - acc) >> K;
        y_val <= x_val;
    end else begin
        acc <= acc;
        y_val <= y_val; // Mantener el valor anterior de y_val si no hay actualización
    end
end

assign y = {W{1'b0}} | (acc >> G)[W-1:0];

endmodule
