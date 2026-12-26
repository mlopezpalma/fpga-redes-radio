module acelerador_seg (
    input  wire clk,
    input  wire rst,

    // Wishbone B4 segmentado
    output reg wb_cyc_o,
    output reg wb_stb_o,
    output reg [1:0] wb_we_o,
    output reg [2:0] wb_adr_o,
    output reg wb_sel_o,
    output reg [31:0] wb_dat_o,

    input  wire wb_cyc_i,
    input  wire wb_stb_i,
    input  wire [1:0] wb_we_i,
    input  wire [2:0] wb_adr_i,
    input  wire wb_sel_i,
    input  wire [31:0] wb_dat_i,

    // Stall y ACK
    output reg wb_stall_o,
    output reg wb_ack_o
);

// Registros de estado
reg [3:0] state;

// Mapeo del acelerador
parameter ID = 4'd0;
parameter CTRL = 4'd1;
parameter A = 4'd2;
parameter B = 4'd3;
parameter ACC = 4'd4;
parameter N = 4'd5;
parameter DESPL = 4'd6;
parameter RES = 4'd7;

// Funciones auxiliares
function [31:0] leer (input wire [3:0] addr);
    case (addr)
        A: return a_reg;
        B: return b_reg;
        ACC: return acc_reg;
        N: return n_reg;
        RES: return res_reg;
        default: return 32'hzzzzzzzz;
    endcase
endfunction

// Registros del acelerador
reg [31:0] a_reg, b_reg, acc_reg, n_reg, res_reg;

// Comportamiento del acelerador
always @(posedge clk) begin
    if (rst) begin
        state <= 4'd0;
        wb_cyc_o <= 1'b0;
        wb_stb_o <= 1'b0;
        wb_we_o <= 2'b00;
        wb_adr_o <= 3'd0;
        wb_sel_o <= 1'b0;
        wb_dat_o <= 32'hzzzzzzzz;
        wb_stall_o <= 1'b0;
        wb_ack_o <= 1'b0;
    end else begin
        case (state)
            4'd0: // Esperando petición
                if (wb_cyc_i && wb_stb_i) begin
                    wb_cyc_o <= 1'b1;
                    wb_stb_o <= 1'b1;
                    wb_we_o <= wb_we_i;
                    wb_adr_o <= wb_adr_i;
                    wb_sel_o <= wb_sel_i;
                    case (wb_adr_o)
                        A: begin
                            a_reg <= wb_dat_i;
                            state <= 4'd1; // Esperando escritura de B
                        end
                        B: begin
                            b_reg <= wb_dat_i;
                            state <= 4'd2; // Esperando lecturas tras escritura de B
                        end
                        ACC: begin
                            acc_reg <= wb_dat_i;
                            state <= 4'd3; // Esperando lectura de N o RES
                        end
                        N: begin
                            n_reg <= wb_dat_i;
                            state <= 4'd3; // Esperando lectura de N o RES
                        end
                        DESPL: begin
                            // No implementado
                            state <= 4'd0; // Vuelve a esperar petición
                        end
                        RES: begin
                            res_reg <= wb_dat_i;
                            state <= 4'd3; // Esperando lectura de N o RES
                        end
                        default: begin
                            state <= 4'd0; // Vuelve a esperar petición
                        end
                    endcase
                end else if (wb_stall_i) begin
                    wb_stall_o <= 1'b1;
                end

            4'd1: // Esperando escritura de B
                if (wb_cyc_i && wb_stb_i && wb_adr_o == A) begin
                    a_reg <= wb_dat_i;
                    state <= 4'd2; // Esperando lecturas tras escritura de B
                end else if (wb_stall_i) begin
                    wb_stall_o <= 1'b1;
                end

            4'd2: // Esperando lecturas tras escritura de B
                if (wb_cyc_i && wb_stb_i && wb_adr_o == B) begin
                    b_reg <= wb_dat_i;
                    state <= 4'd3; // Esperando lectura de N o RES
                end else if (wb_stall_i) begin
                    wb_stall_o <= 1'b1;
                end

            4'd3: // Esperando lectura de N o RES
                if (wb_cyc_i && wb_stb_i && (wb_adr_o == ACC || wb_adr_o == N || wb_adr_o == RES)) begin
                    wb_dat_o <= leer(wb_adr_o);
                    state <= 4'd0; // Vuelve a esperar petición
                end else if (wb_stall_i) begin
                    wb_stall_o <= 1'b1;
                end

            default: begin
                state <= 4'd0; // Vuelve a esperar petición
            end
        endcase
    end
end

// Comportamiento del Stall y ACK
always @(posedge clk) begin
    if (rst) begin
        wb_stall_o <= 1'b0;
        wb_ack_o <= 1'b0;
    end else begin
        case (state)
            4'd2: // Esperando lecturas tras escritura de B
                wb_stall_o <= 1'b1; // No se pueden leer ACC, N o RES hasta que la suma esté hecha
            default:
                wb_stall_o <= 1'b0;
        endcase

        case (state)
            4'd3: // Esperando lectura de N o RES
                wb_ack_o <= 1'b1; // ACK cuando se lea ACC, N o RES
            default:
                wb_ack_o <= 1'b0;
        endcase
    end
end

// Leer es una función y no un bloque, por lo que no puede estar dentro de un siempre
function [31:0] leer (input wire [3:0] addr);
    case (addr)
        A: return a_reg;
        B: return b_reg;
        ACC: return acc_reg;
        N: return n_reg;
        RES: return res_reg;
        default: return 32'hzzzzzzzz;
    endcase
endfunction

// Registros del acelerador
reg [31:0] a_reg, b_reg, acc_reg, n_reg, res_reg;

initial begin
    // Inicialización de los registros
    a_reg = 32'h00000000;
    b_reg = 32'h00000000;
    acc_reg = 32'h00000000;
    n_reg = 32'h00000000;
    res_reg = 32'h00000000;

    // Esperar un ciclo para que los registros estén inicializados
    #1;
end

endmodule
