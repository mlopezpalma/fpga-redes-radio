module mac_doble #(parameter NLOG=10, parameter G=7, parameter WA=16+NLOG) (
	input clk,
	input rst,
	input val,
	input [7:0] a,
	input [26:0] k,
	output reg y1,
	output reg y2,
	output reg [WA-1:0] acc1,
	output reg [WA-1:0] acc2
);

reg [35:0] sp;
reg [35:0] cg3;
reg [7:0] t1, t2;

always @(posedge clk or posedge rst) begin
	if (rst) begin
		y1 <= 8'b0;
		y2 <= 8'b0;
		acc1 <= 0;
		acc2 <= 0;
	end else if (val) begin
		case ({primero, ultimo})
			2'b00: begin
				cg3 <= {sp[35], sp[34:18]};
				t1 <= sp[17:0];
				t2 <= 0;
			end
			2'b01: t2 <= sp[17:0];
			2'b10: begin
				cg3 <= {cg3[34:18], cg3[17] + t2};
				t1 <= t1 + t2;
				t2 <= 0;
			end
			2'b11: begin
				y1 <= sat(floor({acc1, 1'd0} + (2**(desp-1)) / 2**desp), -128, 127);
				y2 <= sat(floor({acc2, 1'd0} + (2**(desp-1)) / 2**desp), -128, 127);
			end
		endcase
		if ({primero, ultimo} != 2'b11) begin
			acc1 <= acc1 + t1;
			acc2 <= acc2 + cg3;
		end
	end
end

endmodule

function [35:0] empaqueta(int k);
	input int k;
	empaqueta = {k >> 18, k & ((1 << 18) - 1)};
endfunction

function [7:0] separa(int P);
	input int P;
	int lo, s2;
	lo = P & ((1 << 18) - 1);
	s2 = (lo < 0) ? lo - (1 << 18) : lo;
	separa = {P >> 18, s2};
endfunction

function [WA-1:0] requant(int acc, int d, bit relu);
	input int acc;
	input int d;
	input bit relu;
	requant = (acc + (d ? (1 << (d - 1)) : 0)) >> d;
	if (!relu) return max(requant, -128);
	return max(min(requant, 127), 0);
endfunction

function [WA-1:0] escalar_empaquetado(int[] as, int[] w1s, int[] w2s, integer g=7);
	input int[] as;
	input int[] w1s;
	input int[] w2s;
	input integer g;
	integer i, j;
	integer acc1, acc2;

	acc1 = 0;
	acc2 = 0;
	for (i = 0; i < as.size(); i = i + g) begin
		for (j = 0; j < min(g, as.size() - i); j = j + 1) begin
			int k = empaqueta(w1s[i+j], w2s[i+j]);
			int p = a * k;
			acc1 = acc1 + {p >> 18};
			acc2 = acc2 + (p & ((1 << 18) - 1));
		end
	end

	return {acc1, acc2};
endfunction

function [WA-1:0] sat(int r, int min_val, int max_val);
	input int r;
	input int min_val;
	input int max_val;
	sat = (r < min_val) ? min_val : ((r > max_val) ? max_val : r);
endfunction
