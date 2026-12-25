module cnn_rapida(
	clk, rst, val_e, sof_e, pix_e[7:0],
	c1_val, p1_val, c2_val, val_s, sof_s,
	c1_pix[31:0], p1_pix[31:0], c2_pix[63:0], pix_s[63:0]
);

	parameter PI = 2;
	parameter PO = 2;
	parameter F = PI * 4;

	input clk, rst, val_e, sof_e;
	input [7:0] pix_e;
	output reg signed [31:0] c1_val, p1_val, c2_val;
	output reg signed [63:0] val_s, sof_s;
	output reg signed [31:0] c1_pix[31:0];
	output reg signed [31:0] p1_pix[31:0];
	output reg signed [63:0] c2_pix[63:0], pix_s[63:0];

	reg signed [7:0] pix_e_reg[3:0];
	reg signed [31:0] c1_val_reg, p1_val_reg;
	reg signed [63:0] val_s_reg, sof_s_reg;
	reg signed [31:0] c1_pix_reg[31:0];
	reg signed [31:0] p1_pix_reg[31:0];
	reg signed [63:0] c2_pix_reg[63:0], pix_s_reg[63:0];

	always @(posedge clk) begin
		if (rst) begin
			c1_val <= 0;
			p1_val <= 0;
			c2_val <= 0;
			val_s <= 0;
			sof_s <= 0;
			c1_pix <= '0;
			p1_pix <= '0;
			c2_pix <= '0;
			pix_s <= '0;

			for (int i = 3; i >= 0; i--) begin
				pix_e_reg[i] <= pix_e;
			end

		end else begin
			if (val_e) begin
				val_s <= 0;
				sof_s <= 0;
				c1_val <= 0;
				p1_val <= 0;
				c2_val <= 0;

				for (int i = 3; i >= 0; i--) begin
					pix_e_reg[i] <= pix_e;
				end

			end else if (!sof_e) begin
				if (c1_pix[31] != c1_pix_reg[31]) sof_s <= sof_s | sof_e;

				for (int i = 3; i >= 0; i--) begin
					c1_val_reg <= c1_val_reg + conv3x3(
						pix_e_reg[i], pix_e_reg[(i+1)%4],
						pix_e_reg[(i+2)%4], pix_e_reg[(i+3)%4]);
				end

				for (int i = 31; i >= 0; i--) begin
					c1_pix_reg[i] <= c1_val_reg;
					p1_val_reg <= p1_val_reg + maxpool2(
						c1_val_reg, c1_val_reg[8+:8],
						c1_val_reg[16+:8], c1_val_reg[24+:8]);
				end

				for (int i = 31; i >= 0; i--) begin
					p1_pix_reg[i] <= p1_val_reg;
					val_s_reg <= val_s_reg + ventana3x3(
						c1_pix_reg[i], c1_pix_reg[(i+1)%32],
						c1_pix_reg[(i+2)%32], c1_pix_reg[(i+3)%32]);
				end

				for (int i = 63; i >= 0; i--) begin
					val_s <= val_s | val_s_reg;
					sof_s <= sof_s | sof_e;

					c2_val_reg <= c2_val_reg + conv3x3(
						p1_pix_reg[i], p1_pix_reg[(i+1)%32],
						p1_pix_reg[(i+2)%32], p1_pix_reg[(i+3)%32]);
				end

				for (int i = 63; i >= 0; i--) begin
					c2_pix_reg[i] <= c2_val_reg;
					pix_s_reg[i] <= pix_s_reg + ventana3x3(
						c2_val_reg, c2_val_reg[8+:8],
						c2_val_reg[16+:8], c2_val_reg[24+:8]);
				end

				for (int i = 63; i >= 0; i--) begin
					pix_s <= pix_s | pix_s_reg;
					sof_s <= sof_s | sof_e;

					if ((i % F) == 0) begin
						c1_val <= c2_val_reg;
						p1_val <= p1_pix_reg[i];
						c2_val <= c2_pix_reg[i];
						val_s <= val_s_reg;
						sof_s <= sof_s | sof_e;

						c2_val_reg <= 0; // Asignación explícita
					end
				end

			end else if ((c1_pix[31] != c1_pix_reg[31]) || (p1_pix[31] != p1_pix_reg[31])) begin
				c1_val <= 0;
				p1_val <= 0;
				c2_val <= 0;

				for (int i = 3; i >= 0; i--) begin
					pix_e_reg[i] <= pix_e;
				end

			end else if ((c2_pix[63] != c2_pix_reg[63]) || (pix_s[63] != pix_s_reg[63])) begin
				c1_val <= 0;
				p1_val <= 0;
				c2_val <= 0;

				for (int i = 3; i >= 0; i--) begin
					pix_e_reg[i] <= pix_e;
				end

			end else sof_s <= sof_s | sof_e;

		end
	end

	assign c1_pix = c1_pix_reg;
	assign p1_pix = p1_pix_reg;
	assign c2_pix = c2_pix_reg;
	assign pix_s = pix_s_reg;

endmodule

module conv3x3(
	input a, b, c, d,
	output z
);

	endmodule

module maxpool2(
	input a[7:0], b[7:0], c[7:0], d[7:0],
	output z
);

	assign z = {{4{a[7]}}, {4{b[7]}}, {4{c[7]}}, {4{d[7]}}}[3:0];
	endmodule

module ventana3x3(
	input a, b, c, d,
	output z
);

	assign z = (a + b + c + d);
	endmodule
