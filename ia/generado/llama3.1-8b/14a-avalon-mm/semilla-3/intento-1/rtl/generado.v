module divisor_avalon (
    input clk,
    input rst,

    // Avalon-MM de 32 bits con direcciones de palabra (3 bits)
    output reg [2:0] avs_address,
    output reg [1:0] avs_read,
    output reg [1:0] avs_write,
    output reg [31:0] avs_writedata,
    output reg [3:0] avs_byteenable,

    // Registros
    input [31:0] id_reg,
    input [31:0] estado_reg,
    input [31:0] dividendo_reg,
    input [31:0] divisor_reg,
    input [31:0] cociente_reg,
    input [31:0] resto_reg,

    // Salidas
    output reg [31:0] readdata,
    output reg waitrequest
);

// Constantes
localparam W = 32;

// Variables internas
reg ocupado;
reg por_cero;
reg [W-1:0] dividendo;
reg [W-1:0] divisor;
reg [W-1:0] cociente;
reg [W-1:0] resto;
reg [W-1:0] trayectoria;
reg [W-1:0] cuenta;

// Comportamiento
always @(posedge clk) begin
    if (rst) begin
        // Reset
        ocupado <= 0;
        por_cero <= 0;
        dividendo <= 0;
        divisor <= 0;
        cociente <= 0;
        resto <= 0;
        trayectoria <= 0;
        cuenta <= 0;

    end else begin
        // Lógica de funcionamiento
        case (avs_address)
            2: begin
                // Lectura o escritura de dividendo
                if (avs_write) begin
                    // Escritura de dividendo
                    dividendo <= ((dividendo & ~mascara_bytes(avs_byteenable)) |
                                  (avs_writedata & mascara_bytes(avs_byteenable)));
                end else begin
                    // Lectura de dividendo
                    readdata <= ((dividendo & ~mascara_bytes(avs_byteenable)) |
                                 (cociente_reg & mascara_bytes(avs_byteenable)));
                end
            end

            3: begin
                // Lectura o escritura de divisor
                if (avs_write) begin
                    // Escritura de divisor
                    divisor <= ((divisor & ~mascara_bytes(avs_byteenable)) |
                                (avs_writedata & mascara_bytes(avs_byteenable)));
                    cociente <= dividendo;
                    resto <= 0;
                    cuenta <= W;
                    ocupado <= 1;
                    por_cero <= (divisor == 0);
                end else begin
                    // Lectura de divisor
                    readdata <= ((divisor & ~mascara_bytes(avs_byteenable)) |
                                 (cociente_reg & mascara_bytes(avs_byteenable)));
                end
            end

            default: begin
                // Otras direcciones
                if (avs_write) begin
                    // Escritura en otras direcciones
                    case (avs_address)
                        4: cociente <= dividendo;
                        5: resto <= 0;
                        default: ;
                    endcase
                end else begin
                    // Lectura en otras direcciones
                    case (avs_address)
                        4: readdata <= cociente_reg;
                        5: readdata <= resto_reg;
                        default: ;
                    endcase
                end
            end

        endcase

        // División con restauración
        if (ocupado) begin
            // Continuar división
            trayectoria <= ((trayectoria << 1) | (cociente >> (W - 1) & 1));
            divisor <= divisor;
            cociente <= ((cociente << 1) | (trayectoria[W-2] == 0));
            resto <= ((trayectoria[W-1] << 1) | (divisor >>(W - 1) & 1));
            cuenta <= cuenta - 1;
            ocupado <= (cuenta != 0);
        end else begin
            // Comenzar división
            if (avs_write && avs_address == 3) begin
                divisor <= ((divisor & ~mascara_bytes(avs_byteenable)) |
                            (avs_writedata & mascara_bytes(avs_byteenable)));
                cociente <= dividendo;
                resto <= 0;
                cuenta <= W;
                ocupado <= 1;
                por_cero <= (divisor == 0);
            end
        end

        // Espera
        if ((ocupado && avs_address in {2, 3, 4, 5}) || (avs_read || avs_write)) begin
            waitrequest <= 1;
        end else begin
            waitrequest <= 0;
        end

    end
end

// Funciones internas
function [31:0] mascara_bytes (input [3:0] be);
begin
    return {32{be[0]}};
end

endmodule
