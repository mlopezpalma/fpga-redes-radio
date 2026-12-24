module acelerador_wb (
    input  wire clk,
    input  wire rst,
    output reg wb_ack_o,
    output reg [31:0] wb_dat_o,

    // Wishbone B4 clásico de 32 bits
    input  wire wb_cyc_i,
    input  wire wb_stb_i,
    input  wire wb_we_i,
    input  wire [3:0] wb_adr_i,
    input  wire [31:0] wb_dat_i
);

// Registros del acelerador
reg [31:0] a, b;
reg [31:0] acc, n;
reg [4:0] despl;

// Estados de la Wishbone
reg ack;

initial begin
    // Inicializar registros con ceros
    a = 32'd0;
    b = 32'd0;
    acc = 32'd0;
    n = 32'd0;
    despl = 5'd0;
end

always @(posedge clk) begin
    if (rst) begin
        // Reset del acelerador
        a <= 32'd0;
        b <= 32'd0;
        acc <= 32'd0;
        n <= 32'd0;
        despl <= 5'd0;
    end else begin
        // Procesar escrituras de A y B
        if (wb_cyc_i && wb_stb_i) begin
            case (wb_adr_i)
                3'b000: begin
                    // Escribir en a
                    a <= mezcla(a, wb_dat_i, wb_sel_i);
                end
                3'b001: begin
                    // Escribir en b
                    b <= mezcla(b, wb_dat_i, wb_sel_i);
                    acc <= (acc + producto(a, b)) & MASCARA;
                    n <= (n + 1) & MASCARA;
                end
            endcase
        end

        // Procesar escritura en despl
        if (wb_cyc_i && wb_stb_i && wb_adr_i == 3'b010) begin
            despl <= wb_dat_i[4:0];
        end

        // Procesar lecturas de los registros
        if (wb_cyc_i && wb_stb_i && ~ack) begin
            case (wb_adr_i)
                3'b000: begin
                    // Leer ID
                    wb_dat_o <= ID;
                end
                3'b001: begin
                    // Leer ACC
                    wb_dat_o <= acc;
                end
                3'b010: begin
                    // Leer N
                    wb_dat_o <= n;
                end
                3'b011: begin
                    // Leer DESPL
                    wb_dat_o <= despl;
                end
                default: begin
                    // Leer RES (ReLU con recuantización a int8)
                    wb_dat_o <= relu8(acc, despl);
                end
            endcase

            // Actualizar ack
            ack <= 1'b1;
        end else begin
            // No hay lectura activa
            ack <= 1'b0;
        end
    end
end

// Funciones auxiliares

function reg [31:0] mezcla (reg [31:0] viejo, reg [31:0] nuevo, wire [3:0] sel);
    reg [31:0] m;
    for (int i = 0; i < 4; i++) begin
        if (sel[i]) begin
            m |= (1 << (8 * i));
        end
    end
    mezcla = (viejo & ~m | nuevo & m) & MASCARA;
endfunction

function reg [31:0] producto (reg [31:0] a, reg [31:0] b);
    reg [31:0] acc;
    for (int i = 0; i < 4; i++) begin
        acc += carriles(a)[i] * carriles(b)[i];
    end
    producto = acc & MASCARA;
endfunction

function reg [31:0] relu8 (reg [31:0] acc, reg [4:0] despl);
    relu8 = min(max(acc >> despl, 0), 127);
endfunction

function wire [3:0] carriles (reg [31:0] palabra);
    for (int i = 0; i < 4; i++) begin
        carriles[i] = int8((palabra >> (8 * i)) & 0xFF);
    end
endfunction

function reg [31:0] int8 (wire [7:0] x);
    if (x[7]) begin
        int8 = x - 256;
    end else begin
        int8 = x;
    end
endfunction

function reg [31:0] con_signo (reg [31:0] v, wire [4:0] bits);
    v &= (1 << bits) - 1;
    if (v >> (bits - 1)) begin
        con_signo = v - (1 << bits);
    end else begin
        con_signo = v;
    end
endfunction

// Definir el puerto wb_sel_i para utilizarlo en las funciones auxiliares
reg [3:0] wb_sel_i;

endmodule
