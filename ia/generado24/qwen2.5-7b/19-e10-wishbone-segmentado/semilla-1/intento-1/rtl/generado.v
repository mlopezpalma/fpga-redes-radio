module acelerador_seg #(parameter ADDR_WIDTH=8) (
	input clk,
	input rst,
	wishbone.slave wb);
	
	localparam A_WIDTH = 32;
	localparam ACCUMULATOR = 4'h2;
	localparam N_REG = 4'h5;
	localparam RESULT_REG = 4'h7;

	reg [ADDR_WIDTH-1:0] state;
	parameter IDLE = 0, ADDR_A = 1, ADDR_B = 2, WRITE_B = 3, READ_ACC = 4, READ_N = 5, READ_RES = 6;
	
	wishbone.master wb_out;
	wire stall;
	
	always @(posedge clk or posedge rst) begin
		if (rst) begin
			state <= IDLE;
			wb_out.cyc <= 0;
			wb_out.stb <= 0;
			wb_out.we <= 0;
			wb_out.adr <= 0;
			wb_out.sel <= 8'b1111;
			wb_out.dat <= 0;
		end else begin
			case (state)
				IDLE: begin
					if (wb.cyc && !stall) begin
						state <= ADDR_A;
						wb_out.adr <= wb.adr_i[ADDR_WIDTH-1:3];
						wb_out.sel <= wb.sel_i;
						wb_out.dat <= 0;
						wb_out.we <= 0;
					end
				end
				ADDR_A: begin
					if (wb.cyc && !stall) begin
						state <= ADDR_B;
						wb_out.adr <= wb.adr_i[ADDR_WIDTH-1:3];
						wb_out.sel <= wb.sel_i;
						wb_out.dat <= 0;
						wb_out.we <= 0;
					end else if (wb.stb && !wb_we) begin
						state <= WRITE_B;
						wb_out.adr <= wb.adr_i[ADDR_WIDTH-1:3];
						wb_out.sel <= wb.sel_i;
						wb_out.dat <= wb.dat_i;
						wb_out.we <= 1;
					end
				end
				ADDR_B: begin
					if (wb.cyc && !stall) begin
						state <= WRITE_B;
						wb_out.adr <= wb.adr_i[ADDR_WIDTH-1:3];
						wb_out.sel <= wb.sel_i;
						wb_out.dat <= 0;
						wb_out.we <= 0;
					end else if (wb.stb && !wb_we) begin
						state <= WRITE_B;
						wb_out.adr <= wb.adr_i[ADDR_WIDTH-1:3];
						wb_out.sel <= wb.sel_i;
						wb_out.dat <= wb.dat_i;
						wb_out.we <= 1;
					end
				end
				WRITE_B: begin
					if (wb.cyc && !stall) begin
						state <= READ_ACC;
						wb_out.adr <= ACCUMULATOR;
						wb_out.sel <= 8'b1111;
						wb_out.dat <= 0;
						wb_out.we <= 0;
					end
				end
				READ_ACC: begin
					if (wb.cyc && !stall) begin
						state <= READ_N;
						wb_out.adr <= N_REG;
						wb_out.sel <= 8'b1111;
						wb_out.dat <= 0;
						wb_out.we <= 0;
					end else if (wb.stb && wb_adr_i[ADDR_WIDTH-3:2] == ACCUMULATOR) begin
						// Accumulator read is valid after write B
						stall <= 1;
						state <= READ_RES;
						wb_out.adr <= RESULT_REG;
						wb_out.sel <= 8'b1111;
						wb_out.dat <= 0;
						wb_out.we <= 0;
					end
				end
				READ_N: begin
					if (wb.cyc && !stall) begin
						state <= READ_RES;
						wb_out.adr <= RESULT_REG;
						wb_out.sel <= 8'b1111;
						wb_out.dat <= 0;
						wb_out.we <= 0;
					end else if (wb.stb && wb_adr_i[ADDR_WIDTH-3:2] == N_REG) begin
						// N read is valid after write B
						stall <= 1;
						state <= READ_RES;
						wb_out.adr <= RESULT_REG;
						wb_out.sel <= 8'b1111;
						wb_out.dat <= 0;
						wb_out.we <= 0;
					end
				end
				READ_RES: begin
					if (wb.cyc) begin
						state <= IDLE;
						stall <= 0;
						wb_out.adr <= 0;
						wb_out.sel <= 8'b1111;
						wb_out.dat <= wb.dat_o;
						wb_out.we <= 0;
					end
				end
			endcase
		end
	end

endmodule
