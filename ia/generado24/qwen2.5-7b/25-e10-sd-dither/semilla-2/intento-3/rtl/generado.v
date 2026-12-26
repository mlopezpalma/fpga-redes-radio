module sd_dither #(parameter W=16, parameter G=5, parameter DB=17)(
	input wire clk,
	input wire rst,
	input wire [W-1:0] x,
	output reg y
);
	localparam bi = W + G;
	reg [bi-1:0] w1;
	reg [DB-1:0] d;
	reg [32-1:0] lfsr;

	always @(posedge clk or posedge rst) begin
		if (rst) begin
			w1 <= 0;
			lfsr <= 32'h80200003;
			y <= 0;
		end else begin
			d <= {DB{lfsr[0]}} - DB'(1 << (DB - 1));
			reg tmp_w1 = w1 + int'({x[W-1:0]} - w1[bi-2:0]) - d;
			w1 <= envuelve(tmp_w1, bi);
			lfsr <= lfsr >> 1 | ((lfsr & 1) ? 32'h80200003 : 0);
			y <= (w1[bi-2] >= 0) ? 1'b1 : 1'b0;
		end
	end

	function [bi-1:0] envuelve(input logic [bi-1:0] v);
		localparam m = 1 << bi;
		return $signed(v + (m >> 1)) % m - (m >> 1) >= 0 ? v : {bi{1'b0}};
	endfunction

endmodule
