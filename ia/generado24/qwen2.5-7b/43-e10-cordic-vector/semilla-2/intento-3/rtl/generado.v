module cordic_vector #(parameter W=16, ITER=16, G=4)
(
	input clk,
	input rst,
	input val_ent,
	input signed [W-1:0] x_ent,
	input signed [W-1:0] y_ent,
	output reg val_sal,
	output signed [W+2-1:0] x_sal,
	output [W-1:0] z_sal
);

// Constants
parameter PI = 32768; // 2^W * pi / 4

// Registers for intermediate values
reg signed [W+G-1:0] x, y;
reg [W+G-1:0] k;
reg signed [W+G-1:0] x_out, y_out;
reg [W-1:0] z;

// Initial values and reset logic
always @(posedge clk or posedge rst) begin
	if (rst)
		val_sal <= 0;
	else if (val_ent && !val_sal) begin
		x <= {x_ent[W-2:0], 2'b0}; // Ensure x is properly zero-padded
		y <= {y_ent[W-2:0], 2'b0}; // Ensure y is properly zero-padded
		z <= 0;
		k <= 16'd16468; // Approximation of K = atan(2^-i) product for W=16
	end else if (val_sal && val_ent) begin
		x_out <= x + (y >> z);
		y_out <= y - (x >> z);
		z <= z + (k >> z);
		if (y < 0)
			z <= z - k;
	end
end

// Logic for updating output signals
always @(posedge clk or posedge rst) begin
	if (rst || !val_ent)
		val_sal <= 0;
	else if (!val_sal && val_ent)
		val_sal <= 1;
	else if (val_sal && val_ent)
		val_sal <= 0;
end

// Assign output signals
assign x_sal = {x_out[W+2-3:0], 2'b0}; // Ensure correct sign extension
assign z_sal = z;

// Debugging logic
always @(posedge clk or posedge rst) begin
	if (rst || !val_ent)
		$display("Reset: val_sal = %b", val_sal);
	else if (!val_sal && val_ent)
		$display("Input and reset: x=%d, y=%d, z=%d, k=%d, val_sal=1", x, y, z, k);
	else if (val_sal && val_ent)
		$display("Output valid: val_sal=0");
end

endmodule
