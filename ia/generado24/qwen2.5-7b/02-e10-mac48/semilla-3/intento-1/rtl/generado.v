module mac #(parameter WA=18, WB=18, WACC=48) (
	input wire clk,
	input wire rst,
	input wire en,
	input wire clr,
	input signed [WA-1:0] a,
	input signed [WB-1:0] b,
	output reg signed [WACC-1:0] acc,
	output reg val
);

	reg signed [WA+WB-1:0] prod;

	always @(posedge clk or posedge rst) begin
		if (rst) begin
			acc <= 0;
			val <= 0;
		end else begin
			if (clr && en) begin
				prod <= a * b;
				acc <= prod;
			end else if (en) begin
				acc <= acc + a * b;
			end
			val <= en | clr;
			for (integer i = 0; i < WACC-1; i=i+1) begin
				if ((acc >> (WACC-1)) != 0)
					acc <= {acc[WACC-2:0], 1'b0} - (1 << WACC);
			end
		end
	end

endmodule
