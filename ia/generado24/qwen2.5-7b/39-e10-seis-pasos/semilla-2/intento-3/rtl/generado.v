module seis_pasos (
	input clk,
	input rst,
	input [2:0] hall,
	input sentido,
	input pwm,
	output reg [5:0] puertas,
	output error
);

parameter [2:0][3:0] tabla = {
	{1, 2, 3}, {4, 1, 2}, {2, 3, 4},
	{3, 4, 1}, {2, 1, 4}, {4, 3, 1}
};

// Estado inicial
reg [2:0] estado = 3'b000;

always @(posedge clk or posedge rst) begin
	if (rst) begin
		estado <= 3'b000;
	end else if (hall == 3'b000 || hall == 3'b111) begin
		puertas <= 6'b0;
		error <= 1;
	end else begin
		case (estado)
			3'b000: if (hall == 3'b001) estado <= 3'b001; // Hall A
			3'b001: if (hall == 3'b010) estado <= 3'b010; // Hall B
			3'b010: if (hall == 3'b011) estado <= 3'b011; // Hall C
			3'b011: if (hall == 3'b100) estado <= 3'b100; // Hall A
			3'b100: if (hall == 3'b101) estado <= 3'b101; // Hall B
			3'b101: if (hall == 3'b110) estado <= 3'b111; // Hall C
			default: estado <= 3'b000;
		endcase
	end
end

always @(posedge clk or posedge rst) begin
	if (rst) begin
		puertas <= 6'b0;
		error <= 1;
	end else if (hall == 3'b000 || hall == 3'b111) begin
		puertas <= 6'b0;
		error <= 1;
	end else begin
		reg [5:0] puertas_n;
		puertas_n[2*tabla[estado][sense] + sense] <= pwm;
		puertas_n[5:3] <= 3'b110 - tabla[estado];
		if (tabla[estado][sense] == 0) puertas_n[2*tabla[estado][!sense] + !sense] <= 1;
		puertas <= puertas_n;
		error <= 0;
	end
end

reg sense;
always @(*) begin
	sense = sentido ? ~tabla[estado][1] : tabla[estado][1];
end

endmodule
