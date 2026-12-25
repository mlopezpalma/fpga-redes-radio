module pasatodo #(parameter W=16, AW=12)(
	input clk,
	input rst,
	input val_ent,
	input [W-1:0] x,
	input [AW-1:0] d,
	input [W-1:0] g,
	output reg y,
	output reg val_sal
);
	reg [W-1:0] v;
	wire signed [W-2:0] p, q, r, s;

	// Función de redondeo al más cercano
	function signed [W-2:0] rnd(signed [W-1:0] p);
		rnd = (p + 2**(W-2)) >> (W - 1);
	endfunction

	// Función de saturación a W bits
	function signed [W-1:0] sat(signed [W-2:0] v);
		if (v < -(1 << (W - 1)))
			sat = -(1 << (W - 1));
		else if (v > ((1 << (W - 1)) - 1))
			sat = (1 << (W - 1)) - 1;
		else
			sat = v;
	endfunction

	always @(posedge clk or posedge rst) begin
		if (rst)
			v <= '0;
		else if (val_ent && (clk != 3'd0))
			v <= sat(x + rnd(v * g), W);
	end

	// Calcular y[n] = sat(v[n-d] - g·v[n])
	q = v + (x * g) >> (W - 1);
	r = q + 2**(W-2);
	s = r >> (W - 1);
	y <= sat(q - s * g, W);

	// Validación de salida
	val_sal <= (y != '0);
endmodule

function signed [W-2:0] rnd(signed [W-1:0] p);
	rnd = (p + 2**(W-2)) >> (W - 1);
endfunction

function signed [W-1:0] sat(signed [W-2:0] v);
	if (v < -(1 << (W - 1)))
		sat = -(1 << (W - 1));
	else if (v > ((1 << (W - 1)) - 1))
		sat = (1 << (W - 1)) - 1;
	else
		sat = v;
endfunction
