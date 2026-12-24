module divisor_avalon #(parameter W=32) (
	input wire clk,
	input wire rst_n,
	output reg [W-1:0] readdata,
	output reg waitrequest,
	input wire avs_address,
	input wire avs_read,
	input wire avs_write,
	input wire [W*4-1:0] avs_writedata,
	input wire [3:0] avs_byteenable
);
	localparam ID = 32'h14A0_0100;
	localparam W = 32;

	reg [W-1:0] dividendo, divisor, cociente, resto;
	wire [W-1:0] mask = {{(W-1){1'b0}}, 1'b1};
	assign waitrequest = (avs_address >= 2 && avs_address <= 5) && (avs_read || avs_write);
	
	always @(posedge clk or negedge rst_n) begin
		if (!rst_n) begin
			cociente <= {W{1'b1}};
			resto <= '0;
			dividendo <= '0;
			divisor <= '0;
			readdata <= ID;
		end else if (waitrequest && avs_address == 2 && avs_write) begin
			if (avs_byteenable[3]) dividendo <= {dividendo[W-1:0], avs_writedata[W*4+7:W*4]};
			if (avs_byteenable[2]) dividendo <= {dividendo[2*W-1:W*4], avs_writedata[W*4+3:W*4]};
			if (avs_byteenable[1]) dividendo <= {dividendo[3*W-1:2*W*4], avs_writedata[W*4+1:W*4]};
			if (avs_byteenable[0]) dividendo <= {dividendo[4*W-1:3*W*4], avs_writedata[W*4+0:W*4]};
		end else if (waitrequest && avs_address == 3 && avs_write) begin
			if (avs_byteenable[3]) divisor <= {divisor[W-1:0], avs_writedata[W*4+7:W*4]};
			if (avs_byteenable[2]) divisor <= {divisor[2*W-1:W*4], avs_writedata[W*4+3:W*4]};
			if (avs_byteenable[1]) divisor <= {divisor[3*W-1:2*W*4], avs_writedata[W*4+1:W*4]};
			if (avs_byteenable[0]) divisor <= {divisor[4*W-1:3*W*4], avs_writedata[W*4+0:W*4]};
		end else if (!waitrequest && avs_address == 4 && avs_read) begin
			readdata <= cociente;
		end else if (!waitrequest && avs_address == 5 && avs_read) begin
			readdata <= resto;
		end
	end

	always @(posedge clk or negedge rst_n) begin
		if (!rst_n) begin
			cociente <= '0;
			resto <= '0;
			dividendo <= '0;
			divisor <= '0;
			cociente <= {W{1'b1}};
			resto <= dividendo;
			waitrequest <= 0;
			readdata <= ID;
		end else if (waitrequest && avs_address == 2 && avs_read) begin
			readdata <= cociente;
		end else if (waitrequest && avs_address == 3 && avs_read) begin
			readdata <= resto;
		end else if (waitrequest && avs_address >= 4 && avs_address <= 5 && avs_read) begin
			readdata <= '0;
		end else if (!waitrequest && avs_address == 2 && avs_write) begin
			if (avs_byteenable[3]) dividendo <= {dividendo[W-1:0], avs_writedata[W*4+7:W*4]};
			if (avs_byteenable[2]) dividendo <= {dividendo[2*W-1:W*4], avs_writedata[W*4+3:W*4]};
			if (avs_byteenable[1]) dividendo <= {dividendo[3*W-1:2*W*4], avs_writedata[W*4+1:W*4]};
			if (avs_byteenable[0]) dividendo <= {dividendo[4*W-1:3*W*4], avs_writedata[W*4+0:W*4]};
		end else if (!waitrequest && avs_address == 3 && avs_write) begin
			if (avs_byteenable[3]) divisor <= {divisor[W-1:0], avs_writedata[W*4+7:W*4]};
			if (avs_byteenable[2]) divisor <= {divisor[2*W-1:W*4], avs_writedata[W*4+3:W*4]};
			if (avs_byteenable[1]) divisor <= {divisor[3*W-1:2*W*4], avs_writedata[W*4+1:W*4]};
			if (avs_byteenable[0]) divisor <= {divisor[4*W-1:3*W*4], avs_writedata[W*4+0:W*4]};
		end else if (!waitrequest && avs_address == 4) begin
			cociente <= '0;
			resto <= dividendo;
			for (integer i = 0; i < W; i = i + 1) begin
				wire [2*W-1:0] rr = {resto << 1, cociente >> (W - 1)};
				cociente <= (rr >= divisor) ? ((rr - divisor) & {{(W-1){1'b0}}, 1'b1}) : rr;
				resto <= (rr >= divisor) ? ((rr - divisor) & {{(W-1){1'b0}}, 1'b1}) : rr;
			end
		end else if (!waitrequest && avs_address == 5) begin
			cociente <= '0;
			resto <= dividendo;
			for (integer i = 0; i < W; i = i + 1) begin
				wire [2*W-1:0] rr = {resto << 1, cociente >> (W - 1)};
				cociente <= (rr >= divisor) ? ((rr - divisor) & {{(W-1){1'b0}}, 1'b1}) : rr;
				resto <= (rr >= divisor) ? ((rr - divisor) & {{(W-1){1'b0}}, 1'b1}) : rr;
			end
		end
	end
endmodule
