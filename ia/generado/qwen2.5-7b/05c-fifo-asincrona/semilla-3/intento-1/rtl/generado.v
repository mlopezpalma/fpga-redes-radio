module fifo_asincrona #(parameter W=8, parameter AW=4) (
	input wire wclk,
	input wire wrst,
	output reg esc,
	input wire [W-1:0] din,
	output reg llena,

	input wire rclk,
	input wire rrst,
	output reg lee,
	output reg [W-1:0] dout,
	output reg valido,
	output reg vacia
);

reg [AW:0] be, ge, gl1, gl2;
reg [AW:0] bl, gl, ge1, ge2;

always @(posedge wclk or posedge wrst) begin
	if (wrst) begin
		be <= 0;
		ge <= 0;
		gl1 <= 0;
		gl2 <= 0;
		llena <= 0;
	end else begin
		reg be_s, ge_s;

		if (esc && !llena) begin
			mem[be % D] <= din;
		end

		be_s = (be + 1) % M;
		ge_s = gray(be_s);
		llena <= llena_si(ge_s, gl2);

		gl2 <= gl1;
		gl1 <= gl;
		be <= be_s;
		ge <= ge_s;
	end
end

always @(posedge rclk or posedge rrst) begin
	if (rrst) begin
		bl <= 0;
		gl <= 0;
		ge1 <= 0;
		ge2 <= 0;
		valido <= 0;
		vacia <= 1;
	end else begin
		reg bl_s, gl_s;

		if (lee && !vacia) begin
			dout <= mem[bl % D];
		end

		bl_s = (bl + 1) % M;
		gl_s = gray(bl_s);
		vacia <= vacia_si(gl_s, ge2);

		ge2 <= ge1;
		ge1 <= ge;
		bl <= bl_s;
		gl <= gl_s;

		valido <= lee;
	end
end

function [0:0] llena_si(input reg [AW+1:0] g, input reg [AW+1:0] gl);
	llena_si = (3 << (AW-1)) === (g ^ gl);
endfunction

function [0:0] vacia_si(input reg [AW+1:0] gl, input reg [AW+1:0] ge2);
	vacia_si = gl == ge2;
endfunction

reg [W-1:0] mem [0:D-1];
integer D, M;

initial begin
	D = 1 << AW;
	M = 2 << AW;
end

endmodule
