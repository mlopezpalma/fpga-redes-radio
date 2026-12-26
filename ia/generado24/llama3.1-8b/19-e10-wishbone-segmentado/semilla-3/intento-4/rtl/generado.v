module acelerador_seg (
    input clk,
    input rst,
    output reg wb_stall_o,
    output reg wb_ack_o,
    output [31:0] wb_dat_o,

    // Wishbone B4 segmentado
    input wb_cyc_i,
    input wb_stb_i,
    input wb_we_i,
    input [2:0] wb_adr_i,
    input [3:0] wb_sel_i,
    input [31:0] wb_dat_i
);

reg [7:0] estado;
reg [31:0] acumulador;
reg [31:0] A, B;

reg [31:0] wb_dat_o_reg; // Declaración de wb_dat_o como reg

function automatic [31:0] producto_escalar (input [31:0] a, input [31:0] b);
    producto_escalar = a * b;
endfunction

function automatic [31:0] con_signo (input [31:0] a);
    if (a[31]) begin
        con_signo = ~a + 1;
    end else begin
        con_signo = a;
    end
endfunction

always @(posedge clk) begin
    if (rst) begin
        estado <= 8'd0;
        acumulador <= 32'd0;
        A <= 32'd0;
        B <= 32'd0;
        wb_stall_o <= 1'b0;
        wb_ack_o <= 1'b0;
        wb_dat_o_reg <= 32'd0; // Inicializar wb_dat_o_reg
    end else begin
        case (estado)
            8'h00: // IDLE
                if (wb_cyc_i && wb_stb_i) begin
                    wb_stall_o <= 1'b0;
                    estado <= 8'h01; // CTRL
                end
            8'h01: // CTRL
                if (wb_adr_i == 3'd1) begin
                    wb_dat_o_reg <= wb_dat_i; // CTRL
                    estado <= 8'h02; // A
                end else if (!wb_cyc_i || !wb_stb_i) begin
                    wb_stall_o <= 1'b0;
                    estado <= 8'h00;
                end
            8'h02: // A
                if (wb_adr_i == 3'd2 && wb_we_i) begin
                    A <= wb_dat_i; // A
                    estado <= 8'h03; // B
                end else if (!wb_cyc_i || !wb_stb_i) begin
                    wb_stall_o <= 1'b0;
                    estado <= 8'h00;
                end
            8'h03: // B
                if (wb_adr_i == 3'd3 && wb_we_i) begin
                    B <= wb_dat_i; // B
                    acumulador <= A + B; // ACC
                    estado <= 8'h04; // ACC
                end else if (!wb_cyc_i || !wb_stb_i) begin
                    wb_stall_o <= 1'b0;
                    estado <= 8'h00;
                end
            8'h04: // ACC
                if (wb_adr_i == 3'd4 && !wb_we_i) begin
                    wb_dat_o_reg <= acumulador; // ACC
                    estado <= 8'h05; // N
                end else if (!wb_cyc_i || !wb_stb_i) begin
                    wb_stall_o <= 1'b0;
                    estado <= 8'h00;
                end
            8'h05: // N
                if (wb_adr_i == 3'd5 && !wb_we_i) begin
                    wb_dat_o_reg <= producto_escalar(A, B); // N
                    estado <= 8'h06; // DESPL
                end else if (!wb_cyc_i || !wb_stb_i) begin
                    wb_stall_o <= 1'b0;
                    estado <= 8'h00;
                end
            8'h06: // DESPL
                if (wb_adr_i == 3'd6 && !wb_we_i) begin
                    wb_dat_o_reg <= con_signo(A + B); // RES
                    estado <= 8'h07; // RES
                end else if (!wb_cyc_i || !wb_stb_i) begin
                    wb_stall_o <= 1'b0;
                    estado <= 8'h00;
                end
            8'h07: // RES
                if (wb_adr_i == 3'd7 && !wb_we_i) begin
                    wb_dat_o_reg <= con_signo(A + B); // RES
                    estado <= 8'h00; // IDLE
                end else if (!wb_cyc_i || !wb_stb_i) begin
                    wb_stall_o <= 1'b0;
                    estado <= 8'h00;
                end
            default: // IDLE
                if (wb_adr_i == 3'd0 && wb_we_i) begin
                    wb_dat_o_reg <= wb_dat_i; // CTRL
                    estado <= 8'h01; // CTRL
                end else if (!wb_cyc_i || !wb_stb_i) begin
                    wb_stall_o <= 1'b0;
                    estado <= 8'h00;
                end
        endcase

        // Actualizar ack si se ha completado la operación actual
        if (estado == 8'h07) begin
            wb_ack_o <= 1'b1;
        end else if ((wb_adr_i != 3'd7 || wb_we_i) && wb_cyc_i && wb_stb_i) begin
            wb_ack_o <= 1'b0;
        end

    end // else (rst)
end // always @(posedge clk)

assign wb_dat_o = wb_dat_o_reg; // Asignar el valor de wb_dat_o_reg a wb_dat_o

endmodule
