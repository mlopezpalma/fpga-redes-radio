module media_exp_k #(parameter W=16, parameter G=8, parameter KB=3) (
	input clk,
	input rst,
	input x[W-1:0],
	input x_val,
	output reg y_reg[W+G:0],
	output reg y_val
);

reg [W-1:0] acc;
reg [KB-1:0] k;

always @(posedge clk or posedge rst) begin
	if (rst) begin
		y_reg <= 0;
		y_val <= 0;
		acc <= 0;
	end else begin
		k <= x[W+G+1-W:W+G+1-1];
		if (x_val) begin
			acc <= acc + ((({W{x[W-1]}} << G) - acc) >> k);
		end
		y_reg <= (acc + (1 << (G - 1))) >> G;
		y_val <= x_val;
	end
end

assign y = y_reg;

endmodule
