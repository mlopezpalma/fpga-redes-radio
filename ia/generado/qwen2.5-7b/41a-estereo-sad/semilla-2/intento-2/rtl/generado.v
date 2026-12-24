module estereo_sad #(parameter ANCHO=160, parameter BPP=8, parameter D=16) (
	input clk,
	input rst,
	input val_e,
	input sof_e,
	input [ANCHO*BPP-1:0] izq_e,
	input [ANCHO*BPP-1:0] der_e,
	output reg dentro_s,
	output reg [D-1:0] disp_s,
	output reg [32-1:0] sad_s
);

parameter W = 3;
localparam D_LOG = $clog2(D);
localparam ANCHO_W = ANCHO - (W - 1);
localparam BPP_IN = BPP * 2;

wire [ANCHO*BPP_IN-1:0] pixel_e = {der_e, izq_e};

window3x3 #(.BPP(BPP_IN)) window (
	.clk(clk),
	.rst(rst),
	.val_in(val_e),
	.sof_in(sof_e),
	.pixels_in(pixel_e),
	.d(D),
	.dentro(dentro_s),
	.disp(disp_s),
	.sad(sad_s)
);

endmodule

module window3x3 #(parameter BPP=16) (
	input clk,
	input rst,
	input val_in,
	input sof_in,
	input [ANCHO*BPP-1:0] pixels_in,
	output reg dentro,
	output reg [D-1:0] disp,
	output reg [32-1:0] sad
);

localparam ANCHO_W = ANCHO - (W - 1);
localparam BPP_IN = BPP * 2;
wire [ANCHO_W*BPP_IN-1:0] pixel_in;

assign pixel_in = pixels_in;

reg [D_LOG-1:0] d;
reg [32-1:0] sad_d[D-1:0];
reg dentro_d[D-1:0];

always @(posedge clk or posedge rst) begin
	if (rst) begin
		dentro <= 0;
		for (integer i = 0; i < D; i = i + 1) begin
			disp[i] <= 0;
			sad_d[i] <= 0;
			dentro_d[i] <= 0;
		end
	end else if (val_in) begin
		wire [ANCHO_W*BPP_IN-1:0] izq = pixel_in[2*ANCHO:BPP];
		wire [ANCHO_W*BPP_IN-1:0] der = pixel_in[BPP-1:0];

		for (integer i = 0; i < D; i = i + 1) begin
			disp_d[i] <= $signed(izq - der << d);
			sad_d[i] <= {32{disp_d[i][31]}};
		end

		wire [ANCHO_W-1:0] y, x;
		y <= ANCHO_W * (pixel_in[BPP_IN-1:BPP] >> 4) + pixel_in[BPP_IN-2:BPP+2];
		x <= ANCHO_W * (pixel_in[BPP_IN-3:BPP+3] >> 4) + pixel_in[BPP_IN-4:BPP+4];

		dentro_d[y, x] <= (y >= W && x >= D + W);
		d <= $signed({x - D, y - W});
	end
end

always @(posedge clk or posedge rst) begin
	if (rst) begin
		dentro <= 0;
	end else if (val_in) begin
		wire [32-1:0] min_sad = {32{sad_d[0][31]}};
		for (integer i = 1; i < D; i = i + 1) begin
			min_sad <= min_sad < sad_d[i] ? min_sad : sad_d[i];
		end
		dentro <= |dentro_d;
		disp <= $signed(min_sad >> (32 - D_LOG));
		sad <= min_sad;
	end
end

endmodule
