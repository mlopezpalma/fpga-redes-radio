module mac #(parameter WA=16, WB=16, WACC=40) (
	input wire clk,
	input wire rst,
	input wire en,
	input wire clr,
	input wire [WA-1:0] a,
	input wire [WB-1:0] b,
	output reg [WACC-1:0] acc,
	output reg val
);
	reg [2*WA-1:0] product;
	
	always @(posedge clk or posedge rst) begin
		if (rst) begin
			acc <= 0;
			val <= 0;
		end else if (en) begin
			product <= a * b;
			if (clr) begin
				acc <= product;
				val <= 1;
			end else begin
				acc <= acc + product;
				val <= 1;
			end
		end else begin
			acc <= acc; // Mantener el valor actual si no hay actividad
			val <= val; // Mantener la validez actual
		end
	end

endmodule
