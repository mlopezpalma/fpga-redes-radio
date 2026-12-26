module ocupacion #(parameter C=15, parameter K=8)(
	input wire clk,
	input wire rst,
	input wire [C-1:0] ocu_val,
	output reg [3:0] sal_c,
	output reg [K:0] sal_n,
	output reg sal_val
);
	reg [C-1:0] counters[C-1:0];
	parameter GROUP_SIZE = 1 << K;
	integer i, j;

	always @(posedge clk or posedge rst) begin
		if (rst) begin
			for (i = 0; i < C; i = i + 1) begin
				counters[i] <= 0;
			end
			sal_c <= 0;
			sal_n <= 0;
			sal_val <= 0;
		end else begin
			reg [K-1:0] group_count[K:0];
			group_count <= '0;

			for (i = 0; i < C; i = i + 1) begin
				if (ocu_val[i]) begin
					group_count[(counters[i] >> K)] <= group_count[(counters[i] >> K)] + 1;
				end
			end

			reg [C-1:0] next_counter[C-1:0];
			next_counter <= '0;

			for (i = 0; i < C; i = i + 1) begin
				if ((counters[i] + group_count[(counters[i] >> K)]) >= GROUP_SIZE) begin
					sal_val <= 1;
					next_counter[i] <= counters[i];
				end else if (sal_val) begin
					sal_c <= sal_c + 1;
					sal_n <= next_counter[sal_c - 1][K-:K+1];
					sal_val <= 0;
				end else begin
					next_counter[i] <= counters[i] + group_count[(counters[i] >> K)];
				end
			end

			counters <= next_counter;
		end
	end
endmodule
