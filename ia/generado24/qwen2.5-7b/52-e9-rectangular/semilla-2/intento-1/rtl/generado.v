module sistolico_rc #(parameter R=2, parameter C=6, parameter W=8, parameter ACC=24)(
	input clk,
	input rst,
	input ent_val,
	input [R-1:0] ent_pri,
	input ent_ult,
	input [(R-1)*W-1:0] a_col,
	input [(C-1)*W-1:0] b_fila,
	output reg sal_val,
	output reg [(R*C*ACC)-1:0] c
);
	localparam K = C;
	reg [K-1:0] k_reg;
	// Registro de entrada del PE y registro del producto (REG)
	reg [W-1:0] a[R-1:0][K-1:0];
	reg [W-1:0] b[K-1:0][C-1:0];
	reg [ACC-1:0] prod[K-1:0];
	// Producto MAC
	wire signed [ACC-1:0] mac_out;
	generate
		if (R + C - 1 <= K) begin : gen_seguientes_sin_hueco
			for (genvar i = 0; i < R; i = i + 1) begin : gen_a_col
				for (genvar j = 0; j < K; j = j + 1) begin : gen_b_fila
					assign a[i][j] = a_col[(i*W)+(j)];
				end
			end
			for (genvar i = 0; i < K; i = i + 1) begin : gen_b_fila
				for (genvar j = 0; j < C; j = j + 1) begin : gen_a_col
					assign b[i][j] = b_fila[(i*W)+(j)];
				end
			end
		end else begin : gen_seguientes_con_hueco
			for (genvar i = 0; i < R; i = i + 1) begin : gen_a_col
				for (genvar j = 0; j < K; j = j + 1) begin : gen_b_fila
					assign a[i][j] = a_col[(i*W)+(j)];
				end
			end
			for (genvar i = 0; i < C; i = i + 1) begin : gen_a_col
				for (genvar j = 0; j < K; j = j + 1) begin : gen_b_fila
					assign b[i][j] = b_fila[(i*W)+(j)];
				end
			end
		end
	endgenerate

	always @(posedge clk or posedge rst) begin
		if (rst) begin
			sal_val <= 0;
			for (integer i = 0; i < R; i = i + 1)
				for (integer j = 0; j < C; j = j + 1)
					c[(R*C*ACC)-1-(i*C+j)*ACC] <= 0;
		end else if (ent_val) begin
			if (k_reg == K-1 && ent_ult) begin
				sal_val <= 1;
				for (integer i = 0; i < R; i = i + 1)
					for (integer j = 0; j < C; j = j + 1)
						c[(R*C*ACC)-1-(i*C+j)*ACC] <= prod[i*C+j];
			end else begin
				sal_val <= 0;
				if (k_reg < K-1) k_reg <= k_reg + 1;
			end
		end else if (ent_val && ent_pri == 0) begin
			k_reg <= 0;
		end
	end

	always @(posedge clk or posedge rst) begin
		if (rst) prod <= 0;
		else begin
			for (integer i = 0; i < K; i = i + 1)
				prod[i] <= a[0][i]*b[i][0];
			if (k_reg < K-1) begin
				for (integer i = 0; i < R; i = i + 1)
					for (integer j = 1; j < C; j = j + 1)
						prod[i*C+j] <= prod[i*C+j-1] + a[i][k_reg+1]*b[k_reg+1][j];
			end
		end
	end
endmodule
