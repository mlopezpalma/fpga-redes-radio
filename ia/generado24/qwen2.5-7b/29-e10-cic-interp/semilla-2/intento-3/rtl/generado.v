module cic_int #(parameter R=8, parameter N=3, parameter M=1, parameter WIN=16, parameter WOUT=16);
	input clk, rst;
	input [WIN-1:0] x;
	input x_val;
	output reg [WOUT-1:0] y;
	output reg y_val;

	// Latencia del filtro
	localparam LATENCIA = N + 2;
	
	// Bits de almacenamiento
	localparam B = WIN + N * $clog2(R * M);
	localparam SH = N * $clog2(R * M) - $clog2(R);

	// Registros para almacenar el estado intermedio
	reg [B-1:0] dl [N-1:0];
	reg [B-1:0] ig [N:0];

	always @(posedge clk or posedge rst) begin
		if (rst) begin
			for (integer i = 0; i < N; i = i + 1) begin
				dl[i] <= 0;
			end
			ig[0] <= 0;
			y_val <= 0;
			y <= 0;
		end else if (x_val) begin
			reg [B-1:0] u, v, ent;

			for (integer k = N-1; k >= 0; k = k - 1) begin
				v = dl[k][B-1:SH] + {B{dl[k][SH]}};
				u = x;
				if (k == N-1)
					ent = u;
				else
					ent = 0;
				dl[k] <= {u, {B{u[SH-1:0]}}};
			end

			for (integer i = 0; i < R; i = i + 1) begin
				ig[N] <= ig[N] + ent;
				for (integer j = N-1; j >= 0; j = j - 1) begin
					if (j == 0)
						ig[j] <= envuelve(ig[j+1] + ig[j]);
					else
						ig[j] <= envuelve(ig[j+1] + ig[j-1]);
				end
			end

			y_val <= 1;
			y <= {WOUT{ig[N][SH+WOUT-1:SH]}};
		end else begin
			y_val <= 0;
			y <= 0;
		end
	end

	function [B-1:0] envuelve(input [B-1:0] v);
		reg [B-1:0] result;
		result = v & ({B{v[B-1]}} - 1);
		if (result >> (B-1))
			result = result - {B{1}};
		return result;
	endfunction
endmodule
