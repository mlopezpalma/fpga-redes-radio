module motor_techo (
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
parameter S = 3;
parameter techo = 255;

reg [31:0] a[P];
integer l, i;

always @(posedge cfg_we or posedge rst) begin
	if (rst) begin
		a <= '{default: 0};
	end else if (cfg_dir == 12'h000) begin
		case (cfg_dato[31:28])
			4'b0000: a[cfg_dato[27:0]] = cfg_dato[31:24] << S;
			default: ;
		endcase
	end else if (cfg_dir == 12'h001) begin
		a[cfg_dato[27:0]] <= cfg_dato[31:0];
	end
end

always @(posedge ent_val or posedge rst) begin
	if (rst) begin
		listo <= 0;
		val_sal <= 0;
		clase <= 4'b0000;
		punt <= 0;
	end else if (ent_val) begin
		for (l=0; l<P; l=l+1) begin
			a[l] = a[l] >> S;
			if (a[l][31:24] > techo)
				a[l] = techo << S;
		end
		punt <= 0;
		for (l=0; l<P; l=l+1) begin
			if (a[l] > punt)
				punt <= a[l];
		end
		clase <= 4'b0000;
		for (i=0; i<NZ; i=i+1) begin
			if (punt == a[i])
				clase <= i;
		end
		listo <= 1;
		val_sal <= 1;
	end else begin
		listo <= 0;
		val_sal <= 0;
	end
end

always @(posedge mem_pide or posedge rst) begin
	if (rst) begin
		mem_acepta <= 0;
		case (mem_dir)
			8*P-1: mem_val = a[P-1];
			default: mem_val = 0;
		endcase
	end else if (mem_pide) begin
		case (mem_dir)
			8*P-1: mem_val = a[P-1];
			default: mem_val = 0;
		endcase
		mem_acepta <= 1;
	end else begin
		mem_acepta <= 0;
	end
end

reg [31:0] rst;
always @(posedge rst) rst <= 0;

endmodule
