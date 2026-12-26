module motor_techo (
	input clk,
	input rst,
	input cfg_we,
	input [11:0] cfg_dir,
	input [31:0] cfg_dato,
	input ent_val,
	input [8*P-1:0] ent_dato,
	output listo,
	output val_sal,
	output [3:0] clase,
	output [WA-1:0] punt,
	input mem_pide,
	input [AM-1:0] mem_dir,
	input [7:0] mem_lon,
	output mem_acepta,
	output mem_val,
	output [8*P-1:0] mem_dato
);
parameter P = 4;
parameter WA = 32;
parameter AM = 36;
parameter S = 5;
parameter techo = 255;

reg [31:0] a[P];
reg [WA-1:0] clase_reg;
reg [8*P-1:0] punt_reg;

always @(posedge clk or posedge rst) begin
	if (rst) begin
		listo <= 0;
		clase_reg <= 4'b0;
		punt_reg <= 32'h0;
	end else if (cfg_we && cfg_dir == 32'd15) begin
		a[cfg_dato[11:8]] <= {26'b0, cfg_dato[7:0]};
	end else if (ent_val) begin
		for (integer i = 0; i < P; i = i + 1) begin
			a[i] <= a[i][31-S] << S;
			if (a[i] > techo) a[i] <= techo;
			else if (a[i] < 0) a[i] <= 0;
		end
		clase_reg <= {4{a[P-1][WA-1]}};
		punt_reg <= {{28{a[P-1][WA-1]}}, a[P-1]};
	end else if (mem_pide && mem_dir == 36'd7) begin
		case (mem_dir[30:24])
			312: mem_dato[31:24] <= techo;
			313: mem_dato <= {{28{a[P-1][WA-1]}}, a[P-1]};
			default: mem_dato <= 0;
		endcase
		mem_acepta <= 1;
		mem_val <= 1;
	end else begin
		listo <= 0;
	end
end

assign val_sal = clase_reg[0];
assign listo = ent_val | (mem_pide & mem_dir == 36'd7);
assign mem_dato[31:24] = (mem_dir == 36'd312) ? techo : 0;
assign mem_dato = (mem_dir == 36'd313) ? {{28{a[P-1][WA-1]}}, a[P-1]} : 0;

endmodule
