module cic_int #(parameter R=8, parameter N=3, parameter M=1, parameter WIN=16, parameter WOUT=16) (
	input clk,
	input rst,
	input signed [WIN-1:0] x,
	input x_val,
	output reg signed [WOUT-1:0] y,
	output reg y_val
);
	localparam B = WIN + N * $clog2(R*M);
	localparam SH = N * $clog2(R*M) - $clog2(R);

	reg [B-1:0] dl [N-1:0][M-1:0];
	reg [B-1:0] ig [N-1:0];

	always @(posedge clk or posedge rst) begin
		if (rst) begin
			for (int i = 0; i < N; i = i + 1) begin
				dl[i][M-2:0] <= 0;
				ig[i] <= 0;
			end
			y_val <= 0;
		end else if (x_val) begin
			reg [B-1:0] u, v, ent;
			int k;

			u = x;
			for (k = 0; k < N; k = k + 1) begin
				v = u - dl[k][M-1];
				dl[k][M-2:0] <= {u, dl[k][M-2]};
				u = v;
			end

			for (int i = 0; i < R; i = i + 1) begin
				ent = i == 0 ? u : 0;
				for (k = N-1; k > 0; k = k - 1) begin
					ig[k] <= {ig[k], ig[k-1]};
				end
				ig[0] <= {ent, ig[0][B-2]};
			end

			y_val <= 1;
			y <= (ig[N-1] >> SH)[WOUT-1:0];
		end else begin
			y_val <= 0;
		end
	end
endmodule
