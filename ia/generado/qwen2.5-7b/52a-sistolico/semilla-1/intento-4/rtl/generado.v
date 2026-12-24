module sistolico #(parameter N=4, parameter W=8, parameter ACC=24) (
	input clk,
	input rst,
	output reg ent_val,
	output reg ent_pri,
	output reg ent_ult,
	output [ACC-1:0][N-1:0] sal_c,
	input [W-1:0] a_col,
	input [W-1:0][N-1:0] b_fila
);
	reg [ACC-1:0][N-1:0] c;
	reg [W-1:0][N-1:0] acc_reg[N*N];
	reg [W-1:0][N-1:0] a_reg[N*N];
	reg [W-1:0][N-1:0] b_reg[N*N];
	integer i, j, k;

	always @(posedge clk) begin
		if (rst) begin
			ent_val <= 0;
			ent_pri <= 0;
			ent_ult <= 0;
			sal_c <= 0;
			for (i = 0; i < N*N; i = i + 1) begin
				a_reg[i] <= 0;
				b_reg[i] <= 0;
				acc_reg[i] <= 0;
			end
			c <= 0;
		end else begin
			if (ent_val) begin
				for (i = 0; i < N*N; i = i + 1) begin
					a_reg[i] <= a_col >> $clog2(N);
					b_reg[i] <= b_fila[$clog2(N)][j];
				end
			end
			if (ent_pri) begin
				for (i = 0; i < N*N; i = i + 1) begin
					acc_reg[i] <= a_reg[i] * b_reg[i];
				end
			end
			if (ent_ult) begin
				sal_val <= 1;
			end
			for (k = 0; k < N-1; k = k + 1) begin
				for (i = 0; i < N; i = i + 1) begin
					j = (N - 1) - i + k;
					if (j >= 0 && j < N) begin
						c[i*N+j] <= c[i*N+j] + acc_reg[i*N+k];
					end
				end
			end
			ent_val <= 0;
			ent_pri <= 0;
			ent_ult <= 0;
		end
	end

endmodule
