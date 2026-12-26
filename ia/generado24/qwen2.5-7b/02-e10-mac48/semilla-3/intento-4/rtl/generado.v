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

	parameter LATENCIA = 3;
	reg signed [WA+WB-1:0] prod;

	always @(posedge clk or posedge rst) begin
		if (rst) begin
			acc <= 0;
			val <= 0;
		end else if (clr && en) begin
			prod <= a * b;
			acc <= prod;
		end else if (en) begin
			acc <= acc + a * b;
		end

		// Actualizar val después de 3 ciclos
		for (integer i = 0; i < LATENCIA-1; i=i+1) begin
			if (i == 2) val <= en | clr;
		end
	end

	always @(posedge clk or posedge rst) begin
		if (rst) begin
			acc <= 0;
		end else if ((acc >> (WACC-1)) != 0) begin
			acc <= {acc[WACC-2:0], 1'b0} - (1 << WACC);
		end
	end

endmodule
