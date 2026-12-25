```verilog
// Acelerador 19a con ACC saturado a 32 bits con signo.
module acelerador_sat (
    input wire clk,
    input wire rst,

    // Wishbone B4 clásico de 19a
    input wire wb_cyc_i,
    input wire wb_stb_i,
    input wire wb_we_i,
    input wire [2:0] wb_adr_i,
    input wire wb_sel_i,
    input wire [31:0] wb_dat_i,

    output reg [31:0] wb_dat_o,
    output reg wb_ack_o
);

// Registro de control
reg [7:0] ctrl;

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd0: begin
                // Se inicializa el ID a su valor correspondiente.
                id <= 32'h19A00100;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd0: // ID
                id <= {8'd1, 24'h000};
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd1: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                a <= {4'h0, 4'h0, 4'h0, 4'h0};
                b <= {4'h0, 4'h0, 4'h0, 4'h0};
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd2: // A
                a <= mezcla(a, wb_dat_i[31:24], wb_sel_i);
            3'd3: // B
                b <= mezcla(b, wb_dat_i[31:24], wb_sel_i);
                t <= con_signo(acc) + producto_escalar(a, b);
                acc <= min(max(t, -2**31), 2**31 - 1) & MASCARA;
                n <= (n + 1) & MASCARA;
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd2: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                despl <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd6: // DESPL
                despl <= wb_dat_i[7:0];
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd3: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                acc <= 32'h00000000;
                n <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd4: // ACC
                relu <= relu8(acc, despl);
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd4: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                res <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd7: // RES
                res <= relu;
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd5: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                n <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd5: // N
                n <= (n + 1) & MASCARA;
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd6: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                despl <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd6: // DESPL
                despl <= wb_dat_i[7:0];
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd4: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                acc <= 32'h00000000;
                n <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd4: // ACC
                relu <= relu8(acc, despl);
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd5: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                res <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd7: // RES
                res <= relu;
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd6: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                acc <= 32'h00000000;
                n <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd5: // N
                n <= (n + 1) & MASCARA;
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd7: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                despl <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd6: // DESPL
                despl <= wb_dat_i[7:0];
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd4: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                acc <= 32'h00000000;
                n <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd4: // ACC
                relu <= relu8(acc, despl);
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd5: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                res <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd7: // RES
                res <= relu;
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd6: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                acc <= 32'h00000000;
                n <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd5: // N
                n <= (n + 1) & MASCARA;
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd7: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                despl <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd6: // DESPL
                despl <= wb_dat_i[7:0];
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd4: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                acc <= 32'h00000000;
                n <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd4: // ACC
                relu <= relu8(acc, despl);
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd5: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                res <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd7: // RES
                res <= relu;
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd6: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                acc <= 32'h00000000;
                n <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd5: // N
                n <= (n + 1) & MASCARA;
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd7: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                despl <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd6: // DESPL
                despl <= wb_dat_i[7:0];
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd4: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                acc <= 32'h00000000;
                n <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd4: // ACC
                relu <= relu8(acc, despl);
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd5: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                res <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd7: // RES
                res <= relu;
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd6: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                acc <= 32'h00000000;
                n <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd5: // N
                n <= (n + 1) & MASCARA;
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd7: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                despl <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd6: // DESPL
                despl <= wb_dat_i[7:0];
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd4: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                acc <= 32'h00000000;
                n <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd4: // ACC
                relu <= relu8(acc, despl);
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd5: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                res <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd7: // RES
                res <= relu;
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd6: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                acc <= 32'h00000000;
                n <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd5: // N
                n <= (n + 1) & MASCARA;
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd7: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                despl <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd6: // DESPL
                despl <= wb_dat_i[7:0];
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd4: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                acc <= 32'h00000000;
                n <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd4: // ACC
                relu <= relu8(acc, despl);
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd5: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                res <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd7: // RES
                res <= relu;
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd6: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                acc <= 32'h00000000;
                n <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd5: // N
                n <= (n + 1) & MASCARA;
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd7: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                despl <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd6: // DESPL
                despl <= wb_dat_i[7:0];
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd4: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                acc <= 32'h00000000;
                n <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd4: // ACC
                relu <= relu8(acc, despl);
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd5: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                res <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd7: // RES
                res <= relu;
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd6: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                acc <= 32'h00000000;
                n <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd5: // N
                n <= (n + 1) & MASCARA;
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd7: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                despl <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd6: // DESPL
                despl <= wb_dat_i[7:0];
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd4: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                acc <= 32'h00000000;
                n <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd4: // ACC
                relu <= relu8(acc, despl);
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd5: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                res <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd7: // RES
                res <= relu;
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd6: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                acc <= 32'h00000000;
                n <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd5: // N
                n <= (n + 1) & MASCARA;
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd7: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                despl <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd6: // DESPL
                despl <= wb_dat_i[7:0];
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd4: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                acc <= 32'h00000000;
                n <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd4: // ACC
                relu <= relu8(acc, despl);
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd5: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                res <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd7: // RES
                res <= relu;
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd6: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                acc <= 32'h00000000;
                n <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd5: // N
                n <= (n + 1) & MASCARA;
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd7: begin
                // Se inicializan los cuatro int8 de A y B a cero.
                despl <= 0;
            end
            default:;
        endcase
    end else if (wb_cyc_i && wb_stb_i) begin
        case (wb_adr_i)
            3'd6: // DESPL
                despl <= wb_dat_i[7:0];
            default:;
        endcase
    end
end

// Mapa de registros
always @(posedge clk) begin
    if (rst) begin
        // Inicialización
        case (ctrl)
            8'd4: begin
                // Se inicializan los cuatro int8 de A y