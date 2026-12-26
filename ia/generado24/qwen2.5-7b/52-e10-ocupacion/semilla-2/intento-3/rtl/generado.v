module sistolico_ocup #(parameter N=4, parameter W=8, parameter ACC=24)(
	input clk,
	input rst,
	input ent_val,
	input [N-1:0] ent_pri,
	input [N-1:0] ent_ult,
	input [N*W-1:0] a_col,
	input [N*W-1:0] b_fila,
	output reg sal_val,
	output [N*N*ACC-1:0] c,
	output reg [31:0] total,
	output reg [31:0] utiles
);
	// Parámetro K
	parameter K = 2 * N - 2; // Latencia ideal

	// Variables de control
	reg [N-1:0] i, j;
	wire [W-1:0] a, b;
	wire signed [ACC-1:0] prod;

	always @(posedge clk or posedge rst) begin
		if (rst)
			i <= 0;
			j <= 0;
			sal_val <= 0;
			total <= 0;
			utiles <= 0;
		else if (ent_val) begin
			a <= a_col[(i*W) + j];
			b <= b_fila[(j*W) + (N-i-1)];
			prod <= $signed(a) * $signed(b);
			if (i == N-1 && j == N-1)
				sal_val <= 1;
			else
				sal_val <= 0;
		end else begin
			i <= i + 1;
			j <= j + 1;
			if (sal_val) begin
				total <= total + 1;
				utiles <= utiles + 1;
			end
		end
	end

	generate
		for (genvar gk = 0; gk < K; gk = gk + 1) begin : MACs
			wire [ACC-1:0] acum;
			reg [ACC-1:0] acum_reg;

			always @(posedge clk or posedge rst) begin
				if (rst)
					acum_reg <= 0;
				else if (~sal_val && i == N-1 && j == N-1)
					acum_reg <= prod;
				else
					acum_reg <= acum + prod;
			end

			assign c[(gk*N*N + i*N + j)] = acum_reg;
		end
	endgenerate

endmodule
