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
	// Registro para almacenar el valor de en con una latencia de 3 ciclos
	reg [3:0] en_reg;

	always @(posedge clk or posedge rst) begin
		if (rst) begin
			acc <= 0;
			val <= 0;
			en_reg <= 4'b0000;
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
			acc <= acc;
			val <= val;
		end
		
		// Actualizar el registro en con una latencia de 3 ciclos
		if (en) begin
			en_reg[0] <= en;
			en_reg[1:3] <= {en, en_reg[2:0]};
		end
	end

	always @(posedge clk or posedge rst) begin
		if (rst) begin
			val <= 0;
		end else if (en_reg == 4'b1001) begin
			val <= 1;
		end
	end
endmodule
