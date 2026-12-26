module espectrometro #(parameter N=64, parameter W=16, parameter L=2)(
	input wire clk,
	input wire rst,
	input wire ent_val,
	input signed [W-1:0] ent_re,
	input signed [W-1:0] ent_im,
	output reg sal_val,
	output reg [log2(N)-1:0] sal_k,
	output reg [2*W+L-1:0] sal_pot
);
	localparam L_VAL = 2**L;
	wire clk_en;
	reg [N-1:0][W-1:0] re;
	reg [N-1:0][W-1:0] im;
	fft #(.N(N), .W(W)) fft_inst (
		.clk(clk),
		.rst(rst),
		.ent_val(ent_val & clk_en),
		.ent_re(re[0]),
		.ent_im(im[0])
	);
	always @(posedge clk or posedge rst) begin
		if (rst) begin
			sal_val <= 1'b0;
			re <= '{default: 0};
			im <= '{default: 0};
			sal_k <= 0;
			sal_pot <= 0;
		end else if (ent_val & clk_en) begin
			for (integer i = 0; i < N; i = i + 1) begin
				re[i] <= ent_re;
				im[i] <= ent_im;
			end
		end
	end

	wire [N-1:0][2*W+L-1:0] potencia;
	generate
		for (integer k = 0; k < N; k = k + 1) begin : gen_potencia
			potencia[k] <= re[k]**2 + im[k]**2;
		end
	endgenerate

	reg [N/L_VAL-1:0][2*W+L-1:0] acumulado;
	always @(posedge clk or posedge rst) begin
		if (rst) begin
			acumulado <= '{default: 0};
		end else if (!clk_en & sal_val == 1'b0) begin
			for (integer j = 0; j < N/L_VAL; j = j + 1) begin
				integer k;
				k = j * L_VAL;
				acumulado[j] <= potencia[k] + potencia[k+1];
				for (k = k + 2; k < k + L_VAL; k = k + 1) begin
					if (k < N)
						acumulado[j] <= acumulado[j] + potencia[k];
				end
			end
		end
	end

	reg [log2(N)-1:0] cont;
	always @(posedge clk or posedge rst) begin
		if (rst) begin
			cont <= 0;
			sal_val <= 0;
		end else if (!clk_en & sal_val == 1'b0) begin
			sal_val <= 1'b1;
			for (integer i = 0; i < L_VAL; i = i + 1) begin
				if (cont == N/L_VAL - 1)
					sal_k <= cont;
				else if (acumulado[cont][2*W+L-1:W] != 0 || acumulado[cont][W-1:0] != 0)
					sal_pot <= acumulado[cont];
				cont <= cont + 1;
			end
			sal_val <= 1'b0;
		end else if (sal_val == 1'b1) begin
			sal_k <= 0;
			sal_pot <= 0;
			cont <= 0;
		end
	end

	wire clk_en_intern = (~clk & rst) | sal_val;
	always @(posedge clk or posedge rst) begin
		if (rst)
			clk_en <= 1'b0;
		else if (clk_en_intern == 1'b1 && clk_en == 1'b0)
			clk_en <= 1'b1;
		else if (clk_en_intern == 1'b0 && clk_en == 1'b1)
			clk_en <= 1'b0;
	end
endmodule

module fft #(parameter N=64, parameter W=16)(
	input wire clk,
	input wire rst,
	input wire ent_val,
	input signed [W-1:0] ent_re,
	input signed [W-1:0] ent_im,
	output reg re[N-1:0],
	output reg im[N-1:0]
);
	// Implementación simplificada de la FFT
	// En una implementación real, se necesitaría un algoritmo completo de FFT
	always @(posedge clk or posedge rst) begin
		if (rst)
			re <= '{default: 0};
			im <= '{default: 0};
		else if (ent_val) begin
			for (integer i = 0; i < N; i = i + 1) begin
				re[i] <= ent_re;
				im[i] <= ent_im;
			end
		end
	end
endmodule
