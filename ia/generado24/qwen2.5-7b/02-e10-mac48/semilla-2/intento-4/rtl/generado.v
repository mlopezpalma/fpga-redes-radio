module mac #(parameter WA=18, WB=18, WACC=48) (
	input  logic clk,
	input  logic rst,
	input  logic en,
	input  logic clr,
	input  logic signed [WA-1:0] a,
	input  logic signed [WB-1:0] b,
	output logic signed [WACC-1:0] acc,
	output logic val
);

	localparam WPROD = WA + WB;

	logic signed [WPROD-1:0] prod;
	always_ff @(posedge clk or posedge rst) begin
		if (rst) begin
			acc <= 0;
			val <= 0;
		end else if (clr && en) begin
			prod <= a * b;
			acc <= prod;
			val <= 1; // Set val to 1 when clr and en are high
		end else if (!en) begin
			val <= val; // Hold the value for 3 cycles
		end else if (en) begin
			if (val == 0) begin
				val <= 1;
			end else if (val == 1) begin
				val <= 2;
			end else if (val == 2) begin
				val <= 3; // Hold the value for 3 cycles
			end else if (val == 3) begin
				val <= 0;
			end
		end
	end

endmodule
