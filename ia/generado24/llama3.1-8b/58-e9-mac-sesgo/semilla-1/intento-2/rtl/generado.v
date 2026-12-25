module mac_sesgo(
	clk,
	rst,
	val,
	primer,
	ultimo,
	a,
	w1,
	w2,
	sesgo1,
	sesgo2,
	desp,
	relu,
	y1,
	y2,
	acc1,
	acc2,
	val_sal
);

parameter NLOG = 10;
parameter G = 7;
parameter WA = 17 + NLOG;

input wire clk, rst;
input wire val, primer, ultimo;
input wire signed [7:0] a;
input wire signed [7:0] w1, w2;
input wire signed [(WA-1):0] sesgo1, sesgo2;
input wire [4:0] desp;
input wire relu;

output reg signed [7:0] y1, y2;
output reg [(WA-1):0] acc1, acc2;
output reg val_sal;

reg signed [(17+NLOG+18-1):0] p;
reg signed [(17+NLOG+18-1):0] p_sum;
reg signed [(17+NLOG+18-1):0] s1, s2;
reg signed [(WA-1):0] acc1_reg, acc2_reg;

always @(posedge clk)
begin
	if (rst == 1'b1) begin
		p <= {17+NLOG+18{1'b0}};
		p_sum <= {17+NLOG+18{1'b0}};
		s1 <= {17+NLOG+18{1'b0}};
		s2 <= {17+NLOG+18{1'b0}};
		acc1_reg <= 0;
		acc2_reg <= 0;
	end
	else begin
		if (val == 1'b1) begin
			p <= {a, w1<<18, w2};
			p_sum <= p_sum + p;
			s1 <= s1 + ((p>>18)+((p[17])<<18));
			s2 <= s2 + (p[17:0]);
		end
	end

always @(posedge clk)
begin
	if (rst == 1'b1) begin
		acc1_reg <= 0;
		acc2_reg <= 0;
	end
	else begin
		if (val == 1'b1) begin
			acc1_reg <= acc1_reg + s1;
			acc2_reg <= acc2_reg + s2;
		end
	end

always @(posedge clk)
begin
	if (rst == 1'b1) begin
		y1 <= {8{1'b0}};
		y2 <= {8{1'b0}};
		val_sal <= 1'b0;
	end
	else begin
		if (val == 1'b1) begin
			y1 <= $signed({(p_sum[17+NLOG+18-1] + ((p_sum>>NLOG)<<(NLOG))),(p_sum[NLOG-1:-(NLOG)]>><<(NLOG))});
			y2 <= $signed({(p_sum[17+NLOG+18-1] + ((p_sum>>NLOG)<<(NLOG))),(p_sum[NLOG-1:-(NLOG)]>><<(NLOG))} + sesgo2);
		end
		else begin
			if (primer == 1'b1) begin
				y1 <= $signed({(p[17+NLOG+18-1] + ((p>>NLOG)<<(NLOG))),(p[NLOG-1:-(NLOG)]>><<(NLOG))});
				y2 <= $signed({(p[17+NLOG+18-1] + ((p>>NLOG)<<(NLOG))),(p[NLOG-1:-(NLOG)]>><<(NLOG))} + sesgo2);
			end
		end

		if (ultimo == 1'b1) begin
			val_sal <= 1'b1;
		end
	end

always @(posedge clk)
begin
	if (rst == 1'b1) begin
		acc1 <= {WA{1'b0}};
		acc2 <= {WA{1'b0}};
	end
	else begin
		if (val == 1'b1) begin
			acc1 <= acc1_reg;
			acc2 <= acc2_reg;
		end
	end

always @(posedge clk)
begin
	if (rst == 1'b1) begin
		y1 <= {8{1'b0}};
	end
	else begin
		if (val == 1'b1 && desp != 18) begin
			y1 <= $signed({(p_sum[17+NLOG+18-1] + ((p_sum>>NLOG)<<(NLOG))),(p_sum[NLOG-1:-(NLOG)]>><<(NLOG))});
		end
		else if (val == 1'b1 && desp == 18) begin
			y1 <= $signed((acc1_reg + ((p_sum[17+NLOG+18-1] + ((p_sum>>NLOG)<<(NLOG)))>>(desp)));
		end
		else begin
			if (primer == 1'b1) begin
				y1 <= $signed({(p[17+NLOG+18-1] + ((p>>NLOG)<<(NLOG))),(p[NLOG-1:-(NLOG)]>><<(NLOG))});
			end
		end

		if (relu == 1'b1) begin
			y1 <= $signed(max(y1,0));
		end
	end
end

assign y2 = $signed({(p_sum[17+NLOG+18-1] + ((p_sum>>NLOG)<<(NLOG))),(p_sum[NLOG-1:-(NLOG)]>><<(NLOG))} + sesgo2);
assign acc1 = acc1_reg;
assign acc2 = acc2_reg;
assign val_sal = ultimo;

endmodule
