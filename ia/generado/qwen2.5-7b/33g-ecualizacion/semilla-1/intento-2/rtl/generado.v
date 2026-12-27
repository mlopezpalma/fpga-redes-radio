module ecualizacion (
	input wire clk, 
	input wire rst,
	input wire val_e,
	input wire sof_e,
	input wire [7:0] pix_e,
	output reg listo_e,
	input wire modo,
	input wire tabla_we,
	input wire [7:0] tabla_dir,
	input wire [7:0] tabla_dato,
	output reg val_s,
	output reg sof_s,
	output reg [7:0] pix_s,
	output reg fin
);
	localparam ANCHO = 160;
	localparam ALTO = 120;
	localparam S = 24;
	localparam N = ANCHO * ALTO;

	// Declaración de la tabla de histograma y ecualización
	wire [7:0] h[255];
	reg [7:0] T[255];

	always @(posedge clk) begin
		if (rst) begin
			listo_e <= 1'b0;
			for (int i = 0; i < 256; i = i + 1)
				h[i] <= 8'd0;
			T[0] <= 8'd0;
			fin <= 1'b0;
		end else if (modo == 0 && sof_e) begin
			if (listo_e) begin
				for (int k = 0; k < 256; k = k + 1)
					T[k] <= h[k] * 8'd19447 + 8'd128;
				fin <= 1'b1;
			end else begin
				for (int i = 0; i < N; i = i + 1)
					h[pix_e[i]] <= h[pix_e[i]] + 1;
				listo_e <= 1'b0;
			end
		end else if (modo == 1 && tabla_we) begin
			T[tabla_dir] <= tabla_dato;
		end
	end

	always @(posedge clk) begin
		if (!listo_e && sof_e)
			val_s <= 1'b1;
		else if (val_s)
			val_s <= 1'b0;

		if (!listo_e && sof_e)
			sof_s <= 1'b1;
		else
			sof_s <= 1'b0;

		if (fin) begin
			for (int k = 0; k < 256; k = k + 1)
				h[k] <= 8'd0;
			fin <= 1'b0;
			T[0] <= 8'd0;
			listo_e <= 1'b1;
		end
	end

	always @(posedge clk) begin
		if (val_e && sof_e) begin
			pix_s <= T[pix_e];
			val_s <= 1'b1;
			sof_s <= 1'b1;
		end else if (!listo_e && val_s) begin
			val_s <= 1'b0;
			sof_s <= 1'b0;
		end
	end

endmodule
