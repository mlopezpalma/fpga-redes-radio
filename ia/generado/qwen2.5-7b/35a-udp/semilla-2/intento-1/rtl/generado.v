module udp_tx #(
    parameter MAC_DST = 16'hFFFF_FFFF_FFFF,
    parameter MAC_SRC = 16'h02_00_00_00_00_30,
    parameter IP_SRC = 32'hC0A8_0A1E,
    parameter IP_DST = 32'hC0A8_0A01,
    parameter PUERTO_SRC = 16'h3000,
    parameter PUERTO_DST = 16'h3001,
    parameter TTL = 8'h40,
    parameter LONG = 8'h40
) (
    input wire clk,
    input wire rst,
    input wire escribe,
    input wire [7:0] dir,
    input wire [7:0] dato,
    output reg tx_en,
    output reg [31:0] txd
);
    localparam PREAMBULO = 8'h55;
    localparam PREAMBULO_LEN = 7;
    localparam PRE_SFD = 8'hD5;
    localparam SFD = {PREAMBULO, PRE_SFD};
    localparam SFD_LEN = PREAMBULO_LEN + 1;

    typedef enum logic [2:0] {
        IDLE,
        WRITE_MAC_DST,
        WRITE_MAC_SRC,
        WRITE_IP_DST,
        WRITE_IP_SRC,
        WRITE_PUERTO_DST,
        WRITE_PUERTO_SRC,
        WRITE_TTL,
        WRITE_LONG,
        WRITE_CABecera,
        WRITE_CARGA,
        WRITE_FCS
    } estado_t;

    estado_t estado, proximo_estado;
    reg [7:0] mac_dst_reg[5];
    reg [31:0] ip_dst_reg, ip_src_reg, puerto_dst_reg, puerto_src_reg, ident_reg, suma_ip_reg;
    reg [31:0] cabecera_reg[42];
    reg [31:0] fcs_reg;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            estado <= IDLE;
            mac_dst_reg <= {5{MAC_DST}};
            ip_dst_reg <= IP_DST;
            ip_src_reg <= IP_SRC;
            puerto_dst_reg <= PUERTO_DST;
            puerto_src_reg <= PUERTO_SRC;
            ident_reg <= 0;
            suma_ip_reg <= constante_ip();
            cabecera_reg <= {42{32'h0}};
            fcs_reg <= 0;
        end else begin
            case (estado)
                IDLE: begin
                    if (escribe) begin
                        estado <= WRITE_MAC_DST;
                    end
                end
                WRITE_MAC_DST: begin
                    mac_dst_reg <= {mac_dst_reg[4:0], dato};
                    if (dir == 5) begin
                        estado <= WRITE_MAC_SRC;
                    end else begin
                        estado <= IDLE;
                    end
                end
                WRITE_MAC_SRC: begin
                    mac_dst_reg <= {mac_dst_reg[9:6], dato, mac_dst_reg[4:0]};
                    if (dir == 5) begin
                        estado <= WRITE_IP_DST;
                    end else begin
                        estado <= IDLE;
                    end
                end
                WRITE_IP_DST: begin
                    ip_dst_reg <= {ip_dst_reg[31:24], dato};
                    if (dir == 3) begin
                        estado <= WRITE_IP_SRC;
                    end else begin
                        estado <= IDLE;
                    end
                end
                WRITE_IP_SRC: begin
                    ip_src_reg <= {ip_src_reg[31:24], dato};
                    if (dir == 3) begin
                        estado <= WRITE_PUERTO_DST;
                    end else begin
                        estado <= IDLE;
                    end
                end
                WRITE_PUERTO_DST: begin
                    puerto_dst_reg <= {puerto_dst_reg[15:8], dato};
                    if (dir == 7) begin
                        estado <= WRITE_PUERTO_SRC;
                    end else begin
                        estado <= IDLE;
                    end
                end
                WRITE_PUERTO_SRC: begin
                    puerto_src_reg <= {puerto_src_reg[15:8], dato};
                    if (dir == 7) begin
                        estado <= WRITE_TTL;
                    end else begin
                        estado <= IDLE;
                    end
                end
                WRITE_TTL: begin
                    ident_reg <= dato << 8 | dato >> 8 & 0x40;
                    estado <= WRITE_LONG;
                end
                WRITE_LONG: begin
                    ident_reg[7] <= dato;
                    estado <= WRITE_CABecera;
                end
                WRITE_CABecera: begin
                    cabecera_reg <= {42{32'h0}};
                    for (integer i = 0; i < 14; i++) begin
                        cabecera_reg[i * 4 +: 8] <= mac_dst_reg[i];
                    end
                    for (integer i = 0; i < 20; i++) begin
                        cabecera_reg[14 + i * 4 +: 8] <= ip_dst_reg[i];
                    end
                    for (integer i = 0; i < 8; i++) begin
                        cabecera_reg[34 + i * 4 +: 8] <= puerto_dst_reg[i];
                    end
                    estado <= WRITE_CARGA;
                end
                WRITE_CARGA: begin
                    cabecera_reg[42 - LONG + dir] <= dato;
                    if (dir == LONG - 1) begin
                        estado <= WRITE_FCS;
                    end else begin
                        estado <= IDLE;
                    end
                end
                WRITE_FCS: begin
                    fcs_reg <= crc32({cabecera_reg[8 +: 42]});
                    estado <= SFD;
                end
                SFD: begin
                    txd <= {txd, SFD};
                    tx_en <= 1;
                    if (dir == SFD_LEN - 1) begin
                        estado <= PREAMBULO;
                    end else begin
                        estado <= IDLE;
                    end
                end
                PREAMBULO: begin
                    txd <= {txd, PREAMBULO};
                    tx_en <= 1;
                    if (dir == PREAMBULO_LEN - 1) begin
                        estado <= CABecera;
                    end else begin
                        estado <= IDLE;
                    end
                end
                CABecera: begin
                    txd <= {txd, cabecera_reg[dir]};
                    tx_en <= 1;
                    if (dir == 42 - 1) begin
                        estado <= HUECO;
                    end else begin
                        estado <= IDLE;
                    end
                end
                HUECO: begin
                    txd <= {txd, 8'h0};
                    tx_en <= 1;
                    if (dir == 39 - 1) begin
                        estado <= IDLE;
                    end else begin
                        estado <= HUECO;
                    end
                end
            endcase
        end
    end

endmodule

function [31:0] constante_ip(input [7:0] long = LONG, input [31:0] ip_src = IP_SRC, input [31:0] ip_dst = IP_DST, input [7:0] ttl = TTL);
    return {4{sum_ip({(ip_src >> 8) & 0xFF, (ip_src >> 16) & 0xFF, (ip_src >> 24) & 0xFF, (ip_src >> 32) & 0xFF})},
            4{sum_ip({(ip_dst >> 8) & 0xFF, (ip_dst >> 16) & 0xFF, (ip_dst >> 24) & 0xFF, (ip_dst >> 32) & 0xFF})},
            4{(ttl << 8) | 17},
            4{20 + 8 + long},
            4{((ip_src >> 24) & 0xFFFF)},
            4{((ip_src >> 16) & 0xFFFF)},
            4{((ip_src >> 8) & 0xFFFF)},
            4{(ip_src & 0xFF)},
            4{((ip_dst >> 24) & 0xFFFF)},
            4{((ip_dst >> 16) & 0xFFFF)},
            4{((ip_dst >> 8) & 0xFFFF)},
            4{(ip_dst & 0xFF)}};
endfunction

function [31:0] sum_ip(input logic [31:0] cab[9]);
    return ~({(cab[0] << 8) | (cab[0] >> 8 & 0xFF),
              (cab[1] << 8) | (cab[1] >> 8 & 0xFF),
              (cab[2] << 8) | (cab[2] >> 8 & 0xFF),
              (cab[3] << 8) | (cab[3] >> 8 & 0xFF),
              (cab[4] << 8) | (cab[4] >> 8 & 0xFF),
              (cab[5] << 8) | (cab[5] >> 8 & 0xFF),
              (cab[6] << 8) | (cab[6] >> 8 & 0xFF),
              (cab[7] << 8) | (cab[7] >> 8 & 0xFF)});
endfunction

function [31:0] crc32(input logic [31:0] datos, input logic [31:0] c = 34'hEDB8_8320);
    for (integer i = 0; i < 32; i++) begin
        if ((c ^ (datos >> i)) & 1) begin
            c = (c >> 1) ^ 34'hEDB8_8320;
        end else begin
            c >>= 1;
        end
    end
    return c;
endfunction

function [7:0] pliega(input logic [31:0] s);
    while (s >> 16) begin
        s = (s & 32'hFFFF) + (s >> 16);
    end
    return s;
endfunction

function [31:0] fcs(input logic [31:0] datos);
    return {4{pliega(sum_ip({(datos >> 8 * k) & 32'hFF for k in {0, 1, 2, 3}}))}};
endfunction
