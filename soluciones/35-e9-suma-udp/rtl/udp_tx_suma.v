// Solución del ejercicio 9 del capítulo 35: 35a-udp con la suma de UDP.
// La suma de la carga se acumula mientras se escribe la RAM (cada dirección
// una sola vez por trama) y se pone a cero al acabar la trama.
module udp_tx_suma #(
    parameter        LONG       = 64,          // bytes de carga (>= 18)
    parameter        AW         = 6,           // bits de dirección de la RAM
    parameter        REG_RAM    = 1,           // registro tras la BRAM (0 o 1)
    parameter [47:0] MAC_DST    = 48'hFFFF_FFFF_FFFF,
    parameter [47:0] MAC_SRC    = 48'h0200_0000_0030,
    parameter [31:0] IP_SRC     = 32'hC0A8_0A1E, // 192.168.10.30
    parameter [31:0] IP_DST     = 32'hC0A8_0A01, // 192.168.10.1
    parameter [15:0] PUERTO_SRC = 16'd30000,
    parameter [15:0] PUERTO_DST = 16'd30001,
    parameter [7:0]  TTL        = 8'd64
) (
    input  wire          clk,
    input  wire          rst,
    input  wire          escribe,     // puerto de escritura de la carga
    input  wire [AW-1:0] dir,
    input  wire [7:0]    dato,
    input  wire          envia,       // pulso: empieza una trama
    output wire          ocupado,     // trama o hueco en curso
    output reg  [7:0]    txd,         // GMII
    output reg           tx_en
);
    // posiciones (en bytes) dentro de la trama
    localparam CAB = 8 + 42;                 // preámbulo, SFD y cabeceras
    localparam FIN = CAB + LONG + 4;         // primer byte después del FCS
    localparam TOT = FIN + 11;               // + hueco (12 con el reposo)
    localparam LON_IP = 20 + 8 + LONG, LON_UDP = 8 + LONG;
    // suma en complemento a uno de las nueve palabras fijas de IPv4
    function [15:0] pliega(input [31:0] s);
        reg [31:0] t;
        begin
            t = s[15:0] + s[31:16];
            pliega = t[15:0] + t[16];
        end
    endfunction
    localparam [31:0] SUMA_FIJA = 32'h4500 + LON_IP + 32'h4000
        + {TTL, 8'd17} + IP_SRC[31:16] + IP_SRC[15:0]
        + IP_DST[31:16] + IP_DST[15:0];
    localparam [15:0] C_IP = pliega(SUMA_FIJA);
    // pseudocabecera (IP origen y destino, protocolo, longitud) y cabecera UDP
    localparam [31:0] SUMA_UDP = IP_SRC[31:16] + IP_SRC[15:0]
        + IP_DST[31:16] + IP_DST[15:0] + 17 + LON_UDP
        + PUERTO_SRC + PUERTO_DST + LON_UDP;

    // CRC-32 reflejado de un byte: ocho pasos del registro serie desplegados
    function [31:0] crc8(input [31:0] c, input [7:0] d);
        integer i;
        reg [31:0] r;
        begin
            r = c;
            for (i = 0; i < 8; i = i + 1)
                r = (r[0] ^ d[i]) ? (r >> 1) ^ 32'hEDB8_8320 : r >> 1;
            crc8 = r;
        end
    endfunction

    // RAM de la carga: escritura y lectura síncronas (una BRAM); con REG_RAM
    // hay un registro más a la salida y se lee un byte por delante
    reg [7:0] mem [0:(1<<AW)-1];
    reg [7:0] leido, leido2;
    wire [AW-1:0] dir_lee;
    reg [31:0] acum;                         // suma de la carga
    always @(posedge clk) begin
        if (rst || (activo && pos == TOT - 1))
            acum <= 0;
        else if (escribe)
            acum <= acum + (dir[0] ? {24'd0, dato} : {16'd0, dato, 8'd0});
    end
    always @(posedge clk) begin
        if (escribe) mem[dir] <= dato;
        leido  <= mem[dir_lee];
        leido2 <= leido;
    end

    // etapa A: contador de posición, identificación y suma de la cabecera
    reg        activo;
    reg [10:0] pos;
    reg [15:0] ident, suma, suma_u;
    wire [16:0] s17 = C_IP + ident;           // suma incremental (RFC 1624)
    wire [15:0] su = ~pliega(pliega(acum) + SUMA_UDP);
    always @(posedge clk) begin
        if (rst) begin
            activo <= 1'b0;
            pos    <= 0;
            ident  <= 16'd0;
        end else if (!activo) begin
            if (envia) begin
                activo <= 1'b1;
                pos    <= 0;
                suma   <= ~(s17[15:0] + s17[16]);
                suma_u <= (su == 16'h0000) ? 16'hFFFF : su;   // RFC 768
            end
        end else if (pos == TOT - 1) begin
            activo <= 1'b0;
            ident  <= ident + 1'b1;
        end else
            pos <= pos + 1'b1;
    end
    assign ocupado = activo;
    assign dir_lee = pos - CAB + REG_RAM;

    // byte de cabecera de cada posición (multiplexor de constantes)
    function [7:0] octeto(input [5:0] k, input [15:0] id, input [15:0] sm,
                          input [15:0] su);
        case (k)
            0, 1, 2, 3, 4, 5:     octeto = MAC_DST[47 - 8*k -: 8];
            6, 7, 8, 9, 10, 11:   octeto = MAC_SRC[95 - 8*k -: 8];
            12: octeto = 8'h08;    13: octeto = 8'h00;    // EtherType IPv4
            14: octeto = 8'h45;    15: octeto = 8'h00;    // versión, IHL, TOS
            16: octeto = LON_IP[15:8]; 17: octeto = LON_IP[7:0];
            18: octeto = id[15:8]; 19: octeto = id[7:0];
            20: octeto = 8'h40;    21: octeto = 8'h00;    // DF, sin fragmentos
            22: octeto = TTL;      23: octeto = 8'd17;    // UDP
            24: octeto = sm[15:8]; 25: octeto = sm[7:0];
            26, 27, 28, 29:       octeto = IP_SRC[239 - 8*k -: 8];
            30, 31, 32, 33:       octeto = IP_DST[271 - 8*k -: 8];
            34: octeto = PUERTO_SRC[15:8]; 35: octeto = PUERTO_SRC[7:0];
            36: octeto = PUERTO_DST[15:8]; 37: octeto = PUERTO_DST[7:0];
            38: octeto = LON_UDP[15:8]; 39: octeto = LON_UDP[7:0];
            40: octeto = su[15:8]; 41: octeto = su[7:0];
            default: octeto = 8'h00;
        endcase
    endfunction

    // etapa B: qué byte toca (la RAM lee a la vez)
    localparam PRE = 3'd0, SFD = 3'd1, CABE = 3'd2, CARGA = 3'd3,
               FCS = 3'd4, NADA = 3'd5;
    reg [2:0]  tipo;
    reg [7:0]  b_cab;
    reg [1:0]  k_fcs;
    wire [5:0] k_cab = pos - 8;
    always @(posedge clk) begin
        b_cab <= octeto(k_cab, ident, suma, suma_u);
        k_fcs <= pos - (CAB + LONG);
        if (rst || !activo)         tipo <= NADA;
        else if (pos < 7)           tipo <= PRE;
        else if (pos == 7)          tipo <= SFD;
        else if (pos < CAB)         tipo <= CABE;
        else if (pos < CAB + LONG)  tipo <= CARGA;
        else if (pos < FIN)         tipo <= FCS;
        else                        tipo <= NADA;
    end

    // etapa C: byte de salida y CRC de todo lo que va entre el SFD y el FCS
    reg  [31:0] crc;
    wire [7:0]  carga = REG_RAM ? leido2 : leido;
    wire [7:0]  b = (tipo == CARGA) ? carga : b_cab;
    wire [31:0] nc = ~crc;
    always @(posedge clk) begin
        tx_en <= (tipo != NADA);
        case (tipo)
            PRE:   txd <= 8'h55;
            SFD:   txd <= 8'hD5;
            FCS:   txd <= nc[8*k_fcs +: 8];
            NADA:  txd <= 8'h00;
            default: txd <= b;
        endcase
        if (tipo == SFD)
            crc <= 32'hFFFF_FFFF;
        else if (tipo == CABE || tipo == CARGA)
            crc <= crc8(crc, b);
    end
endmodule
