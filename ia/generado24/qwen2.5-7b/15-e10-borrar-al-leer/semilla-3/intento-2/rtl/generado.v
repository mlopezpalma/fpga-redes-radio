module histograma #(parameter B=10, parameter W=18) (
	input clk,
	input rst,
	input val,
	input [B-1:0] dato,
	output reg [W-1:0] cuenta,
	input lee,
	input [B-1:0] dir,
	output reg [W-1:0] val_cuenta,
	output listo
);

	parameter MAX = (1 << W) - 1;
	reg [B-1:0] ptr, borrando, a1, v1, r1, aw, nw, vw;
	wire [W-1:0] viejo, nuevo;

	always @(posedge clk or posedge rst) begin
		if (rst) begin
			borrando <= 1;
			ptr <= 0;
			listo <= 0;
			v1 <= 0;
			r1 <= 0;
			vw <= 0;
			val_cuenta <= 0;
			cuenta <= '0;
		end else if (borrando == 1) begin
			ptr <= ptr + 1;
			if (ptr == MAX)
				borrando, listo <= 0;
		end else if (v1 == 1 || r1 == 1) begin
			cuenta <= MAX;
		end else if (val) begin
			cuenta <= cuenta + 1;
		end
	end

	always @(posedge clk or posedge rst) begin
		if (rst) begin
			a1, v1, r1, aw, nw, vw <= '0;
		end else if (borrando == 1) begin
			aw, nw, vw <= ptr;
		end else if (val) begin
			a1, v1, r1, aw, nw, vw <= dato, val, 0, dato, MAX, 1;
		end else if (lee && listo) begin
			r1 <= 1;
		end
	end

	wire we = borrando == 1 || v1 == 1 || r1 == 1;

	generate
		genvar i;
		for (i = 0; i < N; i = i + 1) begin : mem
			reg [W-1:0] mem [0:N-1];
			wire [B-1:0] ra = dir;
			assign mem[ra] = we ? MAX : mem[ra] + (we || val);
			assign viejo = we ? 0 : mem[ra];
			assign nuevo = viejo == MAX ? MAX : viejo + 1;
			assign nw = we ? MAX : mem[ptr];
			assign aw = borrando == 1 ? ptr : a1;
		end
	endgenerate

	always @(posedge clk) begin
		if (we || val)
			mem[dir] <= MAX;
		else if (val)
			cuenta <= cuenta + 1;
		val_cuenta <= r1;
		listo <= borrando == 0 && v1 == 0 && r1 == 0;
	end

endmodule
