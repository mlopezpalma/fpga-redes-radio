module media_exp_k(
    input clk,
    input rst,
    input [W-1:0] x,
    input x_val,
    input [KB-1:0] k,
    output reg [W+G-1:0] y,
    output reg y_val
);

parameter W = 16;
parameter G = 8;
parameter KB = 3;

reg [W+G-1:0] acc;
reg v1;
reg signed[W-1:0] x_signed;

always @(posedge clk) begin
    if (rst) begin
        acc <= 0;
        v1 <= 0;
        y <= 0;
        y_val <= 0;
    end else begin
        // Actualizar la media exponencial
        if (x_val) begin
            x_signed <= x[W-1] ? -{x[W-2:0]} : {x[W-2:0], 1'b0};
            acc <= acc + (((x_signed << G) - acc) >> k);
        end

        // Redondear hacia abajo a W+G bits
        y <= (acc + (1 << (G - 1))) >> G;

        // Actualizar la validez
        v1 <= x_val;
    end
end

endmodule
