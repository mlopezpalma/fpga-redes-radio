module mac_doble #(parameter NLOG=10, parameter G=7, parameter WA=16+NLOG) (
	input clk,
	input rst,
	input val,
	input [7:0] a,
	input [26:0] w1w2,
	output reg y1,
	output reg y2,
	output reg [WA-1:0] acc1,
	output reg [WA-1:0] acc2
);

	localparam D = 18;
	localparam SP_WIDTH = 35; // Width of the accumulated product
	localparam ACC_WIDTH = WA;

	// Internal signals
	reg [26:0] k;
	wire signed [SP_WIDTH-1:0] p;
	wire signed [ACC_WIDTH-1:0] s1, s2;

	always @(posedge clk) begin
		if (rst) begin
			y1 <= 0;
			y2 <= 0;
			acc1 <= 0;
			acc2 <= 0;
		end else if (val) begin
			// Pack w1 and w2 into k
			k <= {w1w2[D-1:0], w1w2[26:D]};
			
			// Calculate the product p = k * a
			p <= k * a;

			// Separate S1 and S2 from p
			s1, s2 = {p[35:18] + p[17], p[17:0]};

			// Accumulate into acc1 and acc2
			if (val && !acc1_valid) begin
				acc1 <= 0;
				acc2 <= 0;
			end else if (val && acc1_valid) begin
				acc1 <= acc1 + s1;
				acc2 <= acc2 + s2;
			end

			// Validity of the accumulated values
			if (val && acc1_valid && (val_sal || acc1_valid_counter == G-1)) begin
				y1 = requant(acc1, 0);
				y2 = requant(acc2, 0);
			end else if (!acc1_valid) begin
				y1 <= 0;
				y2 <= 0;
			end

			// Update validity flag after G cycles
			if (val && acc1_valid && (val_sal || acc1_valid_counter == G-1)) begin
				acc1_valid <= 0;
				acc1_valid_counter <= 0;
			end else if (val) begin
				acc1_valid_counter <= acc1_valid_counter + 1;
			end

			if (!acc1_valid && val_sal) begin
				acc1_valid <= 1;
			end
		end
	end

	// Requantization function
	function automatic wire signed [ACC_WIDTH-1:0] requant(input wire signed [ACC_WIDTH-1:0] acc, input int desp);
		wire signed [ACC_WIDTH-1:0] result;

		if (desp == 0) begin
			result = (acc + 2**128) / 2**128;
		end else if (desp > 0) begin
			result = max((acc + 2**(desp-1)) / 2**desp, 0);
		end else begin
			result = acc;
		end

		return result;
	endfunction

endmodule
