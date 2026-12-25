module cordic_vector #(parameter W=16, ITER=16, G=4)(
	input clk,
	input rst,
	input val_ent,
	input signed [W-1:0] x_ent,
	input signed [W-1:0] y_ent,
	output logic val_sal,
	output signed [W+2-1:0] x_sal,
	output [W-1:0] z_sal
);
	logic signed [W+G-1:0] x, y;
	logic [W-1:0] z;
	logic sign_y;

	// Prerrotación de π si x < 0
	always_ff @(posedge clk or posedge rst) begin
		if (rst)
			x <= 0; y <= 0; z <= 0;
		else if (val_ent) begin
			if (x_ent < 0) begin // Prerrotación de π si x < 0
				x <= -x_ent; y <= -y_ent; z <= -(1 << W);
			end else begin
				x <= x_ent; y <= y_ent;
			end
		end
	end

	// Etapas del CORDIC
	genvar i;
	generate
		for (i = 0; i < ITER; i = i + 1) begin : iter
			always_ff @(posedge clk or posedge rst) begin
				if (rst)
					z <= 0;
				else if (val_ent && x != 0) begin
					logic signed [W+G-1:0] kx, ky;
					kx = y >> i;
					ky = x >> i;

					if (sign_y) begin // Si y < 0
						x <= x - kx; y <= y + ky; z <= z - atan32(i);
					end else begin // Si y >= 0
						x <= x + kx; y <= y - ky; z <= z + atan32(i);
					end

					z <= (z + (1 << (W-1))) % (1 << W) - (1 << (W-1));
				end
			end
		end
	endgenerate

	// Validación de salida
	always_ff @(posedge clk or posedge rst) begin
		if (rst)
			val_sal <= 0;
		else if (val_ent && x == 0)
			val_sal <= 1;
		else
			val_sal <= 0;
	end

	// Asignaciones de salida
	assign x_sal = (x + (1 << G)) >> G;
	assign z_sal = z;

endmodule
