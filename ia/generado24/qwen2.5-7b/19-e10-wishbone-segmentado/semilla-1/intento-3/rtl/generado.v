module acelerador_seg #(
    parameter ADDR_WIDTH = 8
) (
    input clk,
    input rst,
    wishbone.slave wb
);

    localparam A_WIDTH = 32;
    localparam ACCUMULATOR = 4'h2;
    localparam N_REG = 4'h5;
    localparam RESULT_REG = 4'h7;

    reg [ADDR_WIDTH-1:0] state;
    parameter IDLE = 0, ADDR_A = 1, ADDR_B = 2, WRITE_B = 3, READ_ACC = 4, READ_N = 5, READ_RES = 6;

    wire stall;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= IDLE;
            wb.cyc_o <= 0;
            wb.stb_o <= 0;
            wb.we_o <= 0;
            wb.adr_o <= 0;
            wb.sel_o <= 8'b1111;
            wb.dat_o <= 0;
        end else begin
            case (state)
                IDLE: begin
                    if (wb.cyc_i && !stall) begin
                        state <= ADDR_A;
                        wb.adr_o <= wb.adr_i[ADDR_WIDTH-1:3];
                        wb.sel_o <= wb.sel_i;
                        wb.dat_o <= 0;
                        wb.we_o <= 0;
                    end
                end
                ADDR_A: begin
                    if (wb.cyc_i && !stall) begin
                        state <= ADDR_B;
                        wb.adr_o <= wb.adr_i[ADDR_WIDTH-1:3];
                        wb.sel_o <= wb.sel_i;
                        wb.dat_o <= 0;
                        wb.we_o <= 0;
                    end else if (wb.stb_i && !wb_we) begin
                        state <= WRITE_B;
                        wb.adr_o <= wb.adr_i[ADDR_WIDTH-1:3];
                        wb.sel_o <= wb.sel_i;
                        wb.dat_o <= wb.dat_i;
                        wb.we_o <= 1;
                    end
                end
                ADDR_B: begin
                    if (wb.cyc_i && !stall) begin
                        state <= WRITE_B;
                        wb.adr_o <= wb.adr_i[ADDR_WIDTH-1:3];
                        wb.sel_o <= wb.sel_i;
                        wb.dat_o <= 0;
                        wb.we_o <= 0;
                    end else if (wb.stb_i && !wb_we) begin
                        state <= WRITE_B;
                        wb.adr_o <= wb.adr_i[ADDR_WIDTH-1:3];
                        wb.sel_o <= wb.sel_i;
                        wb.dat_o <= wb.dat_i;
                        wb.we_o <= 1;
                    end
                end
                WRITE_B: begin
                    if (wb.cyc_i && !stall) begin
                        state <= READ_ACC;
                        wb.adr_o <= ACCUMULATOR;
                        wb.sel_o <= 8'b1111;
                        wb.dat_o <= 0;
                        wb.we_o <= 0;
                    end
                end
                READ_ACC: begin
                    if (wb.cyc_i && !stall) begin
                        state <= READ_N;
                        wb.adr_o <= N_REG;
                        wb.sel_o <= 8'b1111;
                        wb.dat_o <= 0;
                        wb.we_o <= 0;
                    end else if (wb.stb_i && wb_adr_i[ADDR_WIDTH-3:2] == ACCUMULATOR) begin
                        // Accumulator read is valid after write B
                        stall <= 1;
                        state <= READ_RES;
                        wb.adr_o <= RESULT_REG;
                        wb.sel_o <= 8'b1111;
                        wb.dat_o <= 0;
                        wb.we_o <= 0;
                    end
                end
                READ_N: begin
                    if (wb.cyc_i && !stall) begin
                        state <= READ_RES;
                        wb.adr_o <= RESULT_REG;
                        wb.sel_o <= 8'b1111;
                        wb.dat_o <= 0;
                        wb.we_o <= 0;
                    end else if (wb.stb_i && wb_adr_i[ADDR_WIDTH-3:2] == N_REG) begin
                        // N read is valid after write B
                        stall <= 1;
                        state <= READ_RES;
                        wb.adr_o <= RESULT_REG;
                        wb.sel_o <= 8'b1111;
                        wb.dat_o <= 0;
                        wb.we_o <= 0;
                    end
                end
                READ_RES: begin
                    if (wb.cyc_i) begin
                        state <= IDLE;
                        stall <= 0;
                        wb.adr_o <= 0;
                        wb.sel_o <= 8'b1111;
                        wb.dat_o <= wb.dat_i;
                        wb.we_o <= 0;
                    end
                end
            endcase
        end
    end

endmodule
