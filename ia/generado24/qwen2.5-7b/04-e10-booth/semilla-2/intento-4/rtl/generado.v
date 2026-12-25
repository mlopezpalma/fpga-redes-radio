module booth #(parameter W=16) (
	input wire clk,
	input wire rst,
	input wire inicio,
	input wire [W-1:0] a,
	input wire [W-1:0] b,
	output reg [2*W-1:0] p,
	output reg listo
);
	parameter CICLOS = W / 2;
	logic [W-1:0] multiplicando, acumulador, shiftRegister;
	logic [2:0] digitosBooth;
	logic [31:0] count;

	always_ff @(posedge clk or posedge rst) begin
		if (rst) begin
			multiplicando <= 0;
			acumulador <= 0;
			shiftRegister <= 0;
			count <= 0;
			listo <= 0;
		end else if (inicio) begin
			multiplicando <= a;
			shiftRegister <= {b, 1'b0};
			count <= 0;
			p <= 0;
			listo <= 0;
		end else if (count < CICLOS * 3 - 1) begin
			case (count)
				0: begin
					digitosBooth <= shiftRegister[2:0];
				end
				1, 2: begin
					if (count == 1) begin
						multiplicando <= multiplicando << 2;
					end else if (count == 2) begin
						case (digitosBooth)
							3'b000: ; // No hace nada, suma 0
							3'b001: acumulador <= acumulador + multiplicando;
							3'b010: acumulador <= acumulador - multiplicando;
							3'b100: acumulador <= acumulador + 2 * multiplicando;
							3'b101: acumulador <= acumulador - 2 * multiplicando;
						endcase
					end
				end
				default: begin
					if (count % 3 == 0) begin
						shiftRegister <= shiftRegister >> 2;
					end
				end
			endcase
			count <= count + 1;
		end else if (count == CICLOS * 3) begin
			p <= acumulador;
			listo <= 1;
		end
	end
endmodule
