module sdram_bancos(
    input clk,
    input rst_n,

    // Controlador
    output reg pet_val,
    input  pet_listo,
    output reg pet_esc,
    output reg pet_dir,
    output reg [31:0] pet_dato,
    output reg pet_mas,

    // Lecturas
    output reg lec_val,
    output reg [31:0] lec_dato,

    // Estado
    input  iniciada,

    // SDRAM
    output reg sd_cs_n,
    output reg sd_ras_n,
    output reg sd_cas_n,
    output reg sd_we_n,
    output reg [11:0] sd_ba,
    output reg [31:0] sd_a,
    output reg [31:0] sd_dq,

    // Contadores
    output reg [7:0] cuenta_ACT,
    output reg [7:0] cuenta_PRE,
    output reg [7:0] cuenta_REF,
    output reg [7:0] cuenta_MRS,
    output reg [7:0] cuenta_READ,
    output reg [7:0] cuenta_WRITE
);

// Parámetros de la SDRAM
parameter BANCOS = 4;
parameter FILAS = 2048;
parameter COLUMNAS = 256;
parameter ANCHO = 32;

// Tiempos de la tabla 16 (grado -6)
parameter tRC = 60;
parameter tRCD = 18;
parameter tRP = 18;
parameter tRRD = 12;
parameter tRAS = 42;
parameter tRFC = 60;
parameter tWR = 2;
parameter tMRD = 2;

// Refresco y inicialización
parameter TREFI_US = 15.6;   // 4096 refrescos cada 64 ms
parameter TINIT_US = 200;    // reloj estable antes de la primera orden (nota 11)

// CL y tCK mínimo para grado -6
parameter TCK_MIN_CL2_NS = 10;

reg [31:0] datos;
reg activa[BANCOS];
reg [7:0] t_act[BANCOS];
reg [7:0] t_pre[BANCOS];   // último dato escrito (para tWR)
reg [7:0] t_esc[BANCOS];
reg [7:0] t_act_cual;
reg [7:0] t_ref;
reg [7:0] t_mrs;
reg refrescos[BANCOS];

// Estados de la SDRAM
reg iniciado;

// Contadores de órdenes
reg [7:0] cuenta[ORDENES.size()];

// Dirección actual y fila abierta (para ACT)
reg [11:0] dir_actual;
reg [11:0] fila_abierta;

// Giro del bus de datos
reg giro_dq;

// Autoprecarga
reg autoprecarga;

// Controlador de SDRAM
wire pet_val, pet_listo, pet_esc, pet_dir, pet_mas;
wire lec_val, lec_dato;

assign pet_val = 1'b0;   // No se usa en este diseño
assign pet_listo = 1'b0;   // No se usa en este diseño

// Lecturas y escrituras
always @(posedge clk) begin
    if (rst_n == 1'b0) begin
        sd_cs_n <= 1'b0;
        sd_ras_n <= 1'b0;
        sd_cas_n <= 1'b0;
        sd_we_n <= 1'b0;
        sd_ba <= 12'h000;
        sd_a <= 32'h00000000;
        sd_dq <= 32'h00000000;
    end else begin
        // Lecturas y escrituras
        if (pet_listo) begin
            case (dir_actual[11:10])
                2'b01: begin   // Banco 0, fila 0
                    sd_cs_n <= 1'b0;
                    sd_ras_n <= 1'b0;
                    sd_cas_n <= 1'b1;
                    sd_we_n <= 1'b0;
                    sd_ba <= dir_actual[9:0];
                    sd_a <= datos[dir_actual];
                    sd_dq <= giro_dq ? datos[dir_actual] : 32'h00000000;
                end
                default: begin
                    // Otros bancos y filas
                    sd_cs_n <= 1'b0;
                    sd_ras_n <= 1'b0;
                    sd_cas_n <= 1'b0;
                    sd_we_n <= 1'b0;
                    sd_ba <= dir_actual[9:0];
                    sd_a <= datos[dir_actual];
                    sd_dq <= giro_dq ? datos[dir_actual] : 32'h00000000;
                end
            endcase
        end else begin
            // No está disponible para lectura o escritura
            sd_cs_n <= 1'b1;
            sd_ras_n <= 1'b0;
            sd_cas_n <= 1'b0;
            sd_we_n <= 1'b0;
            sd_ba <= 12'h000;
            sd_a <= 32'h00000000;
            sd_dq <= 32'h00000000;
        end
    end

    // Autoprecarga
    if (autoprecarga) begin
        // ACT con AP en el mismo banco
        sd_cs_n <= 1'b0;
        sd_ras_n <= 1'b0;
        sd_cas_n <= 1'b0;
        sd_we_n <= 1'b0;
        sd_ba <= fila_abierta[9:0];
        sd_a <= datos[fila_abierta];
    end

    // Giro del bus de datos
    if (pet_dir) begin
        giro_dq <= ~giro_dq;
    end
end

// Estado actual y refrescos
always @(posedge clk) begin
    if (rst_n == 1'b0) begin
        iniciado <= 1'b0;
        datos <= 'h00000000;
        activa <= {BANCOS{1'b0}};
        t_act <= {BANCOS{8'hFF}};
        t_pre <= {BANCOS{8'hFF}};
        t_esc <= {BANCOS{8'hFF}};
        t_act_cual <= 8'hFF;
        t_ref <= 8'hFF;
        t_mrs <= 8'hFF;
        refrescos <= {BANCOS{8'hFF}};
    end else begin
        // Estado actual y refrescos
        if (iniciado) begin
            // Refresco
            if (t_ref == 8'hFF) begin
                t_ref <= 0;
                refrescos <= {BANCOS{0}};
            end

            // ACT con AP en el mismo banco
            if (autoprecarga && activa[0] != fila_abierta) begin
                activa[0] <= fila_abierta;
                t_act[0] <= t_act_cual;
            end

            // Lecturas y escrituras
            case (dir_actual[11:10])
                2'b01: begin   // Banco 0, fila 0
                    if (pet_val) begin
                        datos[dir_actual] <= sd_dq;
                        t_esc[0] <= t_act_cual;
                    end
                end
                default: begin
                    // Otros bancos y filas
                    if (pet_val) begin
                        datos[dir_actual] <= sd_dq;
                        t_esc[0] <= t_act_cual;
                    end
                end
            endcase

            // Refresco tardío
            if (t_ref < 8'hFF && refrescos[0] == 8'hFF) begin
                refrescos[0] <= t_ref + TREFI_US;
            end

            // Inicialización completa
            if (iniciado && t_mrs > 8'hFF) begin
                iniciado <= 1'b1;
            end
        end else begin
            // No está disponible para lectura o escritura
            iniciado <= 1'b0;
            datos <= 'h00000000;
            activa <= {BANCOS{1'b0}};
            t_act <= {BANCOS{8'hFF}};
            t_pre <= {BANCOS{8'hFF}};
            t_esc <= {BANCOS{8'hFF}};
            t_act_cual <= 8'hFF;
            t_ref <= 8'hFF;
            t_mrs <= 8'hFF;
            refrescos <= {BANCOS{8'hFF}};
        end
    end

endmodule
