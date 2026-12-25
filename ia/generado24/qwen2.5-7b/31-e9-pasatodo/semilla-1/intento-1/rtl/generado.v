module pasatodo #(parameter W=16, AW=12)(
	input clk, rst,
	input val_ent, x[W-1:0],
	input [AW-1:0] d,
	input [W-1:0] g,
	output reg val_sal,
	output reg [W-1:0] y
);
	reg [W-1:0] v;
	wire signed [W-2:0] p, q, r, s;
	assign p = x + (v * g) >> (W - 1);
	assign q = v + (p * g) >> (W - 1);
	always @(posedge clk or posedge rst) begin
		if (rst)
			v <= '0;
		else if (val_ent && (clk != 3'd0))
			v <= q;
	end
	assign r = p + 2**(W-2);
	assign s = r >> (W - 1);
	assign y = sat(v - s * g, W);
	assign val_sal = v != '0;
endmodule

function signed [W-1:0] sat(signed [W-2:0] v, integer W=16);
	if (v < -(1 << (W - 1)))
		sat = -(1 << (W - 1));
	else if (v > ((1 << (W - 1)) - 1))
		sat = (1 << (W - 1)) - 1;
	else
		sat = v;
endfunction

function signed [W-2:0] rnd(signed [W-1:0] p, integer W=16);
	rnd = (p + 2**(W-2)) >> (W - 1);
endfunction
