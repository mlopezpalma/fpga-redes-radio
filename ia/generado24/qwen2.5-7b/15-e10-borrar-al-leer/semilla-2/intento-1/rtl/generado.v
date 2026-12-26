module histograma #(parameter B=10, parameter W=18) (
	input clk,
	input rst,
	input val,
	input [B-1:0] dato,
	output reg [W-1:0] cuenta,
	input lee,
	input [B-1:0] dir,
	output reg val_cuenta,
	output listo
);

reg [W-1:0] mem [2**B-1:0];
reg borrando, ptr, v1, r1;
reg [W-1:0] aw, nw, vw;

initial begin
	cuenta = 0;
	val_cuenta = 0;
	listo = 0;
end

always @(posedge clk) begin
	if (rst) begin
		borrando <= 1;
		ptr <= 0;
		v1 <= 0;
		r1 <= 0;
		vw <= 0;
	end else if (borrando == 1) begin
		mem[ptr] <= 0;
		ptr <= ptr + 1;
		if (ptr == 2**B - 1) begin
			borrando <= 0;
			listo <= 1;
		end
	end else if (val && listo) begin
		vw <= 1;
		nw <= dato + 1;
		if (nw == 2**W - 1) nw <= 2**W - 1;
		mem[aw] <= nw;
		v1 <= 1;
	end else if (lee && !val && listo) begin
		cuenta <= mem[dir];
		val_cuenta <= r1;
		listo <= 0;
		r1 <= 1;
	end
end

assign aw = ptr;
assign vw = v1;
assign r1 = r1 & val_cuenta;

endmodule
