module c8b10b(
	input clk,
	output reg cod_val,
	output [9:0] cod,
	output cod_rd,
	input ent_val,
	input [7:0] ent_dato,
	input [2:0] ent_k,
	input rst
);

reg [4:0] x;
reg [2:0] y;
reg [4:0] dato;
reg [5:6] c6;
reg [3:4] c4;
reg rd4, rd6;

always @(posedge clk or posedge rst) begin
	if (rst) begin
		x <= 5'b00111;
		y <= 3'bx;
		dato <= 8'h00;
		cod_val <= 0;
		cod <= 10'b0000000000;
		cod_rd <= 0;
	end else if (ent_val) begin
		case (dato)
			5'b00111: c6 <= 6'b100111; // D.31
			5'b00110: c6 <= 6'b011101; // D.30
			5'b00101: c6 <= 6'b101101; // D.29
			5'b00100: c6 <= 6'b110001; // D.28
			5'b00011: c6 <= 6'b110101; // D.27
			5'b00010: c6 <= 6'b101001; // D.26
			5'b00001: c6 <= 6'b011001; // D.25
			5'b00000: c6 <= 6'b111000; // D.24
			default : c6 <= 6'b111001; // D.23
		endcase

		case (dato)
			5'b00111: begin
				c4 <= 4'b1011; // K.28.y
				if (rd6) c4 <= ~c4;
			end
			default : begin
				y = dato[7:5];
				case (y)
					3'b001: c4 <= 4'b1011; // D.x.1
					3'b010: c4 <= 4'b1001;
					3'b100: c4 <= 4'b0101;
					3'b101: c4 <= 4'b1100;
					3'b110: c4 <= 4'b1101;
					3'b111: c4 <= 4'b1010;
					default : c4 <= 4'b0110; // D.x.0
				endcase
				if (rd6) begin
					case (y)
						3'b001, 3'b111: c4 <= ~c4;
						3'b010, 3'b100: if (c4[2] ^ c4[3]) c4 <= ~c4;
						default : c4 <= c4;
					endcase
				end else begin
					case (y)
						3'b001, 3'b111: c4 <= ~c4;
						3'b010, 3'b100: if (c4[2] ^ c4[3]) c4 <= ~c4;
						default : c4 <= c4;
					endcase
				end
			end
		endcase

		case (dato)
			5'b00111: rd6 <= 1; // K.28.y
			default : rd6 <= 0;
		endcase

		case (dato)
			5'b00111: begin
				cod_val <= 1;
				cod <= {c6[5], c6[4:3], c4};
				cod_rd <= ~rd6;
			end
			default : begin
				cod_val <= 0;
				cod <= 10'b0000000000;
				cod_rd <= rd6;
			end
		endcase
	end
end

assign cod_val = ent_val;
assign cod = {c6[5], c6[4:3], c4};
assign cod_rd = ~rd6;

endmodule
