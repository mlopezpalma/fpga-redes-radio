module motor_techo #(parameter P=54, parameter NZ=8, parameter Memoria=16, parameter AM=9, parameter WA=3, parameter 8P=32) (
	input wire cfg_we,
	input wire [11:0] cfg_dir,
	input wire [31:0] cfg_dato,
	input wire ent_val,
	input wire [8*P-1:0] ent_dato,
	output reg listo,
	output reg val_sal,
	output reg [3:0] clase,
	output reg [WA-1:0] punt,
	input wire mem_pide,
	input wire [AM-1:0] mem_dir,
	input wire [7:0] mem_lon,
	output reg mem_acepta,
	output reg [8*P-1:0] mem_val,
	output reg [8*P-1:0] mem_dato
);
reg [31:0] desc[4*P-1:0];
reg [31:0] w[3:0][32*P-1:0];
reg [31:0] b[3:0][P-1:0];
reg [7:0] S[3:0];
reg [8:0] techo[3:0];

always @(posedge cfg_we or posedge rst) begin
	if (rst)
		for (integer i=0; i<4*P; i=i+1) desc[i] <= 32'b0;
	else if (cfg_dir == 32'h0 && ent_val) begin
		case (cfg_dir[19:16])
			4'd0: for (integer i=0; i<4*P; i=i+1) desc[i] <= cfg_dato;
			4'd1: for (integer i=0; i<32*P; i=i+1) w[cfg_dir[15:12]][i] <= cfg_dato;
			4'd2: for (integer i=0; i<P; i=i+1) b[cfg_dir[15:12]][i] <= cfg_dato;
			4'd3: S[cfg_dir[15:12]] <= cfg_dato[7:0];
			4'd4: techo[cfg_dir[15:12]] <= cfg_dato[8];
		endcase
	end
end

always @(posedge clk or posedge rst) begin
	if (rst)
		listo <= 1'b0;
	else if (ent_val && ent_dato != 32'h0) begin
		punt <= {7'd0, ent_dato[8*P-1:8*(P-NZ)]};
		for (integer i=0; i<4; i=i+1)
			if (desc[i*P+NZ] == 32'h0) begin
				w[i][punt] <= {S[i], techo[i]};
				b[i][punt/P] <= ent_dato[8*(P-NZ)+7:8*(P-NZ)];
				S[i] <= 8'b0;
				techo[i] <= 9'd255;
			end
		listo <= 1'b1;
	end else listo <= 1'b0;
end

always @(posedge clk or posedge rst) begin
	if (rst)
		val_sal <= 1'b0;
	else if (mem_pide && mem_dir == 32'h0) begin
		case (mem_dir[19:16])
			4'd0: mem_acepta <= 1'b1;
			4'd1: mem_val <= desc[mem_dir[15:12]*P+mem_dir[7:0]];
			4'd2: mem_val <= w[mem_dir[15:12]][mem_dir[7:0]];
			4'd3: mem_val <= b[mem_dir[15:12]][mem_dir[7:0]/NZ];
			4'd4: mem_val <= {8'b0, S[mem_dir[15:12]]};
			4'd5: mem_val <= techo[mem_dir[15:12]];
		endcase
	end else begin
		mem_acepta <= 1'b0;
		case (mem_dir[19:16])
			4'd0: mem_val <= desc[mem_dir[15:12]*P+mem_dir[7:0]];
			4'd1: mem_val <= w[mem_dir[15:12]][mem_dir[7:0]];
			4'd2: mem_val <= b[mem_dir[15:12]][mem_dir[7:0]/NZ];
			4'd3: mem_val <= {8'b0, S[mem_dir[15:12]]};
			4'd4: mem_val <= techo[mem_dir[15:12]];
		endcase
	end
end

always @(posedge clk or posedge rst) begin
	if (rst)
		clase <= 4'b0;
	else if (listo && ent_dato != 32'h0) begin
		reg [8*P-1:0] x, a[3:0];
		for (integer i=0; i<4; i=i+1) a[i] = b[i][0];
		x = ent_dato;
		for (integer i=0; i<P-NZ; i=i+1)
			a[(i+NZ)/NZ] <= {S[NZ*(i+NZ)/P], x >> S[NZ*(i+NZ)/P]};
		if (listo) begin
			for (integer i=NZ; i<P; i=i+1)
				a[i/NZ] <= min(max(a[i/NZ] >> S[i/NZ], 0), techo[i/NZ]);
			clase <= a[3][8*P-9:8*(P-NZ)];
		end
	end
end

function [8*P-1:0] min (input [8*P-1:0] x, input [8*P-1:0] y);
begin
	if (x < y)
		min = x;
	else
		min = y;
end

function [8*P-1:0] max (input [8*P-1:0] x, input [8*P-1:0] y);
begin
	if (x > y)
		max = x;
	else
		max = y;
end

endmodule
