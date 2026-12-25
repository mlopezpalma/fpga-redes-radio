module contador_seg #(parameter W=32, parameter L=16)(
	input wire clk,
	input wire rst,
	output wire [W-1:0] alto
);
	wire [L-1:0] baja;
	wire [W-L-1:0] alta;
	reg [L-1:0] baja_reg;

	always_ff @(posedge clk or posedge rst) begin
		if (rst)
			baja <= 0;
		else if (baja == 'h20 - 1)
			baja <= 0;
		else
			baja <= baja + 1;
	end

	assign alta = {W-L{1'b0}, baja};

	always_ff @(posedge clk or posedge rst) begin
		if (rst)
			baja_reg <= 0;
		else if (baja == 'h20 - 1 && baja != 0)
			baja_reg <= 1;
		else
			baja_reg <= 0;
	end

	assign alto = baja_reg;
endmodule
