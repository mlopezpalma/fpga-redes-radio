module integrador_asim #(parameter W=16, parameter A=20) (
	input wire clk,
	input wire rst,
	input wire x_val,
	input wire resta,
	input signed [W-1:0] x,
	output reg signed [A-1:0] y,
	output reg sat
);
	always @(posedge clk or posedge rst) begin
		if (rst) begin
			y <= 0;
			sat <= 0;
		end else if (x_val) begin
			reg signed [W+1:0] s;
			s = y + x * resta;
			
			if (s > (2 << A-1) - 1 || s < -(1 << A)) begin
				y <= (2 << A-1) - 1; // Máximo valor permitido
				sat <= 1;
			end else if (s == (2 << A-1) - 1) begin
				// Mantener el valor en el límite superior
				if (resta) y <= y - x;
				else y <= y + x;
				sat <= 0;
			end else if (s == -(1 << A)) begin
				// Mantener el valor en el límite inferior
				if (resta) y <= y - x;
				else y <= y + x;
				sat <= 0;
			end else begin
				y <= s;
				sat <= 0;
			end
		end
	end
endmodule
