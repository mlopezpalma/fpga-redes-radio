module sdram_bancos(
    input clk,
    input rst_n,

    // controlador
    output logic pet_val,      // petición válida (1 ciclo)
    output logic [3:0] pet_listo,     // estado del controlador (4 ciclos)
    output logic pet_esc,        // escritura
    output logic pet_dir,       // dirección
    output logic pet_dato,      // dato
    output logic pet_mas,       // máscara

    input lec_val,              // lectura válida (1 ciclo)
    input [31:0] lec_dato,      // dato de la lectura

    // memoria
    output logic sd_cs_n,
    output logic sd_we_n,
    output logic sd_ras_n,
    output logic sd_cas_n,

    output logic [7:0] sd_ba2,
    output logic [8:0] sd_a3,

    inout wire [31:0] sd_dq
);

parameter BANCOS = 4; // número de bancos

logic [10:0] fila, col;
logic [3:0] banco;

logic [1:0] sd_ras, sd_cas;
logic [2:0] sd_we;
logic [7:0] sd_ba;
logic [8:0] sd_a;
logic [31:0] sd_dqm;

logic [31:0] datos [BANCOS-1:0];

logic fin;

always @(posedge clk) begin
    if (!rst_n) begin
        fila <= 11'd0;
        col <= 9'd0;
        banco <= 4'd0;
        pet_val <= 1'b0;
        pet_listo <= 4'b0000;
        sd_cs_n <= 1'b1;
        sd_we_n <= 1'b1;
        sd_ras_n <= 1'b1;
        sd_cas_n <= 1'b1;
        sd_ba2 <= 8'h00;
        sd_a3 <= 9'd0;
        sd_dq <= 32'bx;
    end else begin
        // controlador
        if (pet_val) begin
            case (pet_listo)
                4'b0000: begin
                    pet_listo <= 4'b0001;
                    fila <= direccion[10:2];
                    col <= direccion[1:0];
                    banco <= direccion[3:2];
                end
                4'b0001: begin
                    pet_listo <= 4'b0010;
                    sd_cs_n <= ~pet_esc;
                    sd_we_n <= ~pet_esc & ~pet_dato;
                    sd_ras_n <= ~pet_esc & ~pet_dir;
                    sd_cas_n <= ~pet_esc & pet_dir;
                    sd_ba2 <= banco << 6 | col[7:4];
                    sd_a3 <= fila << 8 | col[3:0];
                end
                4'b0010: begin
                    pet_listo <= 4'b0100;
                    if (pet_dato) begin
                        datos[banco] <= lec_dato;
                    end else begin
                        sd_dq <= lec_dato;
                    end
                end
                default: fin <= 1'b1;
            endcase
        end

        // memoria
        if (!fin) begin
            sd_ras <= !pet_esc & pet_dir;
            sd_cas <= !pet_esc & ~pet_dir;
            sd_we <= !pet_esc & pet_dato ? 3'b001 : 3'b000;
            sd_ba <= banco << 6 | col[7:4];
            sd_a <= fila << 8 | col[3:0];
        end
    end
end

// dirección en forma de {fila, columna, banco}
function [10:0] direccion;
    input [31:0] dir;
    begin
        direccion = (dir >> 9) & 2047 | (dir >> 6) & 255 | (dir >> 4) & 15;
    end
end

// dato de la lectura
assign lec_dato = fin ? datos[banco];

// refresco cada TREFI ciclos
logic [31:0] sd_ref;

always @(posedge clk) begin
    if (!rst_n) begin
        sd_ref <= 32'd0;
    end else begin
        sd_ref <= (sd_ref + 1) % TREFI;
    end
end

parameter TREFI = 4096;

endmodule
