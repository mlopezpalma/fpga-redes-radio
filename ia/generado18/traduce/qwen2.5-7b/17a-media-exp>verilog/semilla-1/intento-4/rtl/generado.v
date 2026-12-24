module media_exp (
    input clk,
    input rst,
    input [W-1:0] x,
    input x_val,
    output reg [W-1:0] y,
    output reg y_val
);
parameter W = 16;
parameter K = 4;
parameter G = 4;

reg [W+G-1:0] acc = 0;
wire signed [W+G:0] dif;
reg [W+G-1:0] red;

always @(posedge clk) begin
    if (rst) begin
        acc <= 0;
        y_val <= 0;
    end else begin
        if (x_val) begin
            // Calculate the difference and reduction
            dif = {W+G{1'b0}} << G - $signed(x) + acc >> 1;
            red = acc + {W+G-1{1'b0}} << (G - 1);
            acc <= acc + dif >> K;
        end
        y_val <= x_val;
    end
end

assign y = {W{1'b0}} + red >> G;

// $readmemh("file.hex", acc); -- Esta línea no es necesaria para inicializar el acumulador en este contexto.

endmodule
