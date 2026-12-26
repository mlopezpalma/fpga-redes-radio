module comprueba_fcs(
    input  wire clk,
    input  wire rst,
    input  wire [7:0] rxd,
    input  wire rx_dv,
    output reg bueno
);

// Registros para almacenar la trama en proceso de validación
reg [31:0] crc_data;
reg [7:0] byte_actual;

// Estado del CRC-32
reg [23:0] crc_estado;

// Constantes y módulos necesarios
localparam SFD = 8'hD5;
localparam FCS_LEN = 4; // Longitud del FCS en bytes

module crc_32(
    input  wire clk,
    input  wire rst,
    input  wire [7:0] byte,
    output reg [23:0] crc_estado
);

// Implementación CRC-32 de Ethernet
reg [23:0] crc;
always @(posedge clk or posedge rst) begin
    if (rst) begin
        crc <= 24'h000000;
    end else begin
        // Cálculo del polinomio générico g(x) = x^32 + x^26 + x^23 + x^22 + x^16 + x^12 + x^11 + x^10 + x^8 + x^7 + x^5 + x^4 + 1
        crc <= (crc << 1) ^ ((byte[0] ^ crc[23]) << 24 | byte[7:1]);
    end
end

assign crc_estado = crc;

endmodule // crc_32

// Módulo principal
always @(posedge clk or posedge rst) begin
    if (rst) begin
        crc_data <= '0;
        bueno <= 1'b0;
    end else begin
        // Procesamiento de la trama GMII
        if (rx_dv) begin
            case (byte_actual)
                8'h00: begin
                    // Preámbulo
                    crc_data <= {crc_data, 24'h000000};
                end
                8'hD5: begin
                    // SFD
                    crc_data <= {crc_data, 24'h000000};
                end
                default: begin
                    // Bytes de datos y FCS
                    crc_data <= {crc_data, byte_actual << 16};
                    crc_32 crc_inst (
                        .clk(clk),
                        .rst(rst),
                        .byte(byte_actual),
                        .crc_estado(crc_estado)
                    );
                    if (crc_estado == 24'hDEBB20E3) begin
                        bueno <= 1'b1;
                    end else begin
                        bueno <= 1'b0;
                    end
                end
            endcase
        end else begin
            // Fin de la trama, verificamos el CRC-32
            if (crc_estado == 24'hDEBB20E3) begin
                bueno <= 1'b1;
            end else begin
                bueno <= 1'b0;
            end
        end

        // Procesamiento del byte actual
        case (byte_actual)
            SFD: byte_actual <= 8'hD5; // SFD
            default: byte_actual <= rxd[7:0]; // Bytes de datos y FCS
        endcase
    end
end

// Módulo para generar tramas aleatorias con cambios en la longitud del frame
module generador_tramas(
    input  wire clk,
    output reg [7:0] rxd
);

reg [15:0] seed;
always @(posedge clk) begin
    seed <= seed + 1;
end

function [7:0] generar_byte();
    // Genera un byte aleatorio con probabilidad de cambio (8%)
    if (seed[14]) begin
        return {seed[13], seed[12], seed[11], seed[10], seed[9], seed[8], seed[7], seed[6]};
    end else begin
        return 8'h00;
    end
endfunction

always @(posedge clk) begin
    rxd <= generar_byte();
end

// Módulo para enviar tramas al módulo principal
module envia_tramas(
    input  wire clk,
    output reg [7:0] rxd
);

reg [15:0] seed;
always @(posedge clk) begin
    seed <= seed + 1;
end

function [7:0] generar_byte();
    // Genera un byte aleatorio con probabilidad de cambio (8%)
    if (seed[14]) begin
        return {seed[13], seed[12], seed[11], seed[10], seed[9], seed[8], seed[7], seed[6]};
    end else begin
        return 8'h00;
    end
endfunction

always @(posedge clk) begin
    rxd <= generar_byte();
end

// Módulo para enviar tramas de longitud fija (35 bytes)
module envia_trama_fija(
    input  wire clk,
    output reg [7:0] rxd
);

reg [15:0] seed;
always @(posedge clk) begin
    seed <= seed + 1;
end

function [7:0] generar_byte();
    // Genera un byte aleatorio con probabilidad de cambio (8%)
    if (seed[14]) begin
        return {seed[13], seed[12], seed[11], seed[10], seed[9], seed[8], seed[7], seed[6]};
    end else begin
        return 8'h00;
    end
endfunction

always @(posedge clk) begin
    case (seed)
        16'd0: rxd <= 8'b10101010; // Primer byte de la trama fija
        default: rxd <= generar_byte(); // Bytes restantes de la trama fija
    endcase
end

// Instanciación de módulos y generación de señales de entrada
reg [7:0] rxd_fija;
wire bueno_fijo;

generador_tramas gen_tramas (
    .clk(clk),
    .rxd(rxd)
);

envia_trama_fija env_fija (
    .clk(clk),
    .rxd(rxd_fija)
);

// Combinación de señales de entrada
assign rxd = (seed < 16'd100) ? rxd_fija : rxd;

// Instancia del módulo principal y generación de señal de salida
comprueba_fcs comprueba (
    .clk(clk),
    .rst(rst),
    .rxd(rxd),
    .rx_dv(rx_dv),
    .bueno(bueno)
);

endmodule // comprueba_fcs
