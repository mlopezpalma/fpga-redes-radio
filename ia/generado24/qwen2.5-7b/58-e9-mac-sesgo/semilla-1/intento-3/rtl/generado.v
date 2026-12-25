module mac_sesgo (
	input clk, rst,
	input val, primero, ultimo,
	input [7:0] a,
	input [15:0][7:0] w1, w2,
	input [WA-1:0] sesgo1, sesgo2,
	input [4:0] desp,
	output reg y1, y2,
	output reg [WA-1:0] acc1, acc2,
	output reg val_sal
);
	localparam G = 7;
	localparam NLOG = 10;
	localparam WA = 17 + NLOG;

	// Presumidor k = w1[15:8]*2^18 + w2[15:8]
	reg [16:0] k;
	wire [35:0] p;
	assign k = {w1[0][15:8], w2[0]} << 18 | {w2[0][15:8], w1[0]};
	mult mult (
		.a(a),
		.b(k),
		.p(p)
	);

	wire [35:0] P;
	assign P = p;

	reg [17:0] S1, S2;
	always @(posedge clk or posedge rst) begin
		if (rst) begin
			S1 <= 0;
			S2 <= 0;
		end else if (val && primero) begin
			S1 <= P[35:18];
			S2 <= P[17:0];
		end
	end

	wire [WA-1:0] acc1, acc2;
	always @(posedge clk or posedge rst) begin
		if (rst) begin
			acc1 <= 0;
			acc2 <= 0;
		end else if (ultimo) begin
			acc1 <= S1 + sesgo1;
			acc2 <= S2 + sesgo2;
		end
	end

	wire [7:0] y1, y2;
	always @(posedge clk or posedge rst) begin
		if (rst) begin
			y1 <= 0;
			y2 <= 0;
		end else if (!desp || acc1 >= 0) begin
			y1 <= {acc1[WA-1], acc1[(WA-1)-:8]};
			y2 <= {acc2[WA-1], acc2[(WA-1)-:8]};
		end else if (acc1 > -128 && acc1 < 0) begin
			y1 <= {1'b1, acc1[(WA-1)-:7]};
			y2 <= {1'b1, acc2[(WA-1)-:7]};
		end else if (acc1 >= -128) begin
			y1 <= 0;
			y2 <= 0;
		end else if (acc1 < -128 && acc1 > -256) begin
			y1 <= {1'b1, {7{1'b1}}};
			y2 <= {1'b1, {7{1'b1}}};
		end else if (acc1 >= -256) begin
			y1 <= 0;
			y2 <= 0;
		end else if (acc1 < -256 && acc1 > -384) begin
			y1 <= {1'b1, {7{1'b0}}};
			y2 <= {1'b1, {7{1'b0}}};
		end else if (acc1 >= -384) begin
			y1 <= 0;
			y2 <= 0;
		end else if (acc1 < -384 && acc1 > -512) begin
			y1 <= {1'b1, {7{1'b1}}};
			y2 <= {1'b1, {7{1'b1}}};
		end else if (acc1 >= -512) begin
			y1 <= 0;
			y2 <= 0;
		end
	end

	wire val_sal = val && ultimo;

endmodule
