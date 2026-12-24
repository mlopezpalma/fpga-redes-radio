module coma_fija #(parameter WA=16, parameter FA=15, parameter WB=16, parameter FB=15, parameter WO=16, parameter FO=15) (
	input logic clk,
	input logic rst,
	input logic val_ent,
	input [WA-1:0] a,
	input [WB-1:0] b,
	input [2:0] modo,
	input sat,
	output reg desb,
	output reg [WO-1:0] y
);
	logic signed [WA+WB-1:0] p;
	logic signed [FO:0] y_int;

	always_ff @(posedge clk or posedge rst) begin
		if (rst) begin
			p <= 0;
			y <= 0;
			desb <= 0;
		end else if (val_ent) begin
			p <= a * b; // Multiplicación de enteros
		end
	end

	always_comb begin
		case (modo)
			0: y_int = p[FO+1:FA+FB-FO]; // Truncar
			1: if ((p >> (FA+FB-FO)) & 1) y_int = redondea(p, FA+FB-FO, 1); else y_int = p[FO+1:FA+FB-FO];
			2: if (((p >> (FA+FB-FO)) & 1) ^ ((p >> (FA+FB-FO-1)) & 1)) y_int = redondea(p, FA+FB-FO, 2); else y_int = p[FO+1:FA+FB-FO];
			3: if ((p >> (FA+FB-FO)) & 1) y_int = -((~(p >> (FA+FB-FO+1)) + 1) >> (FA+FB-FO)); else y_int = p[FO+1:FA+FB-FO];
			default: y_int = p[FO+1:FA+FB-FO];
		endcase
		y, desb = ajusta(y_int, WO, sat);
	end

endmodule

function [FO:0] redondea(input logic signed [FO+1:0] p, input integer k, input integer modo);
	logic [FO:0] resultado;
	case (modo)
		0: resultado = p[k-1+:FO];
		1: if ((p >> k) & 1) resultado = (p + (1 << (k - 1))) >> k; else resultado = p >> k;
		2: if (((p >> k) & 1) ^ ((p >> (k - 1)) & 1)) resultado = (p + (1 << (k - 1))) >> k; else resultado = p >> k;
		3: if ((p >> k) & 1) resultado = -(~(p >> (k + 1)) + 1) >> k; else resultado = p >> k;
	endcase
	redondea = resultado;
endfunction

function [WO-1:0] ajusta(input logic signed [FO:0] s, input integer wo, input logic sat);
	logic [WO-1:0] resultado;
	if (s[wo] == 1) begin
		if (sat)
			resultado = {wo{1'b1}};
		else
			resultado = {{wo{1'b0}}, s[wo-1:0]};
	end else if (s != 0) begin
		if (sat)
			resultado = {wo{1'b0}};
		else
			resultado = s;
	end else begin
		resultado = 0;
	end
	ajusta = resultado;
endfunction
