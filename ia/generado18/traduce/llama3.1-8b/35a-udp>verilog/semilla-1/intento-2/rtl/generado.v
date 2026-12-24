module udp_tx (
    // Entradas
    input clk,
    input rst,
    input escribe,
    input [AW-1:0] dir,
    input [7:0] dato,
    input envia,

    // Salidas
    output ocupado,
    output [7:0] txd,
    output tx_en
);

    parameter LONG = 64;
    parameter AW = 6;
    parameter REG_RAM = 1;
    parameter MAC_DST = 48'hFFFFFFFFFFFF;
    parameter MAC_SRC = 48'h020000000030;
    parameter IP_SRC = 32'hC0A80A1E;
    parameter IP_DST = 32'hC0A80A01;
    parameter PUERTO_SRC = 30000;
    parameter PUERTO_DST = 30001;
    parameter TTL = 64;

    // Constantes
    localparam CAB = 8 + 42;
    localparam FIN = CAB + LONG + 4;
    localparam TOT = FIN + 11;

    // Tipos de datos
    typedef logic [7:0] byte_t;
    typedef logic [31:0] word_t;

    // Funciones
    function byte_t pliega (word_t s);
        begin
            return {s[15:8], s[7:0]};
        endfunction

    function word_t suma_fija ();
        word_t s;
        begin
            s = 32'h4500 + 20 + 8 + LONG + 16'h4000 + TTL * 256 + 17;
            return {s[31:16], s[15:0]};
        endfunction

    function byte_t octeto (natural k, id, sm);
        word_t v;
        begin
            logic [15:0] LON_IP = 16'h4500 + 8 + LONG;
            logic [15:0] LON_UDP = 16'h0000;

            v = {MAC_DST, MAC_SRC, 16'h0800,
                LON_IP, id, 16'h4000,
                TTL, 16'h11, sm, IP_SRC, IP_DST,
                PUERTO_SRC, PUERTO_DST, LON_UDP};
            for (int i = 0; i <= 41; i++) begin
                if (k == i) begin
                    return v[335-8*i+7:328-8*i];
                end
            end
        endfunction

    // Registros
    reg [AW-1:0] pos;
    reg byte_t leido, leido2, b_cab, b;
    reg ocupado, activo;
    reg [15:0] ident, suma;
    reg [2:0] tipo;

    // Puertos de entrada y salida
    input clk, rst, escribe, envia;
    input [AW-1:0] dir;
    input [7:0] dato;
    output ocupado;
    output [7:0] txd;
    output tx_en;

    // Módulo para calcular CRC-32
    crc_paralelo crc32 (
        .clk(clk),
        .rst(rst),
        .inicio(inicio),
        .dato(b),
        .dato_val(dato_val),
        .crc(nc),
        .residuo_ok(residuo_ok)
    );

    // Inicialización de los registros
    initial begin
        pos = 0;
        activo = 0;
        ident = 0;
        suma = 0;
        tipo = 3'd0;
    end

    // Proceso principal
    always @(posedge clk) begin
        if (rst == 1'b1) begin
            activo <= 1'b0;
            pos <= 0;
            ident <= 0;
        end else if (activo == 1'b0) begin
            if (envia == 1'b1) begin
                activo <= 1'b1;
                pos <= 0;
                suma = suma_fija();
            end
        end else if (pos == TOT-1) begin
            activo <= 1'b0;
            ident <= ident + 1;
        end else begin
            pos <= pos + 1;
        end

        // Etapa A: preparación de la transmisión
        leido = mem[pos];
        if (REG_RAM == 1) begin
            leido2 = leido;
        end

        // Etapa B: selección del tipo de dato y configuración de los puertos
        b_cab = octeto(to_integer(pos), ident, suma);
        k_fcs = {pos[CAB+LONG-1:CAB]};
        if (rst == 1'b1 || activo == 1'b0) begin
            tipo = 3'd3;
        end else if (pos < 7) begin
            tipo = 3'd0;
        end else if (pos == 7) begin
            tipo = 3'd1;
        end else if (pos < CAB) begin
            tipo = 3'd2;
        end else if (pos < CAB + LONG) begin
            tipo = 3'd3;
        end else if (pos < FIN) begin
            tipo = 3'd4;
        end else begin
            tipo = 3'd3;
        end

        // Etapa C: configuración de los puertos y envío del dato
        tx_en <= 1'b0 when (tipo == 3'd3) else 1'b1;
        case (tipo)
            3'd0 : txd <= 8'h55;
            3'd1 : txd <= 8'hD5;
            3'd4 : txd <= nc[8*k_fcs+7:8*k_fcs];
            default : txd <= b;
        endcase
    end

endmodule

// Módulo para calcular CRC-32
module crc_paralelo (
    input clk,
    input rst,
    input inicio,
    input [7:0] dato,
    input dato_val,
    output reg [31:0] crc,
    output residuo_ok
);

    // Registros
    reg [31:0] crc_reg;
    reg [31:0] dat;

    // Proceso principal
    always @(posedge clk) begin
        if (rst == 1'b1) begin
            crc_reg <= 32'hFFFFFFFF;
            dat <= 32'h00000000;
        end else if (inicio == 1'b1) begin
            crc_reg <= 32'hFFFFFFFF;
            dat <= dato;
        end else if (dato_val == 1'b1) begin
            crc_reg = {crc_reg[30:0], dat};
        end else begin
            crc_reg = crc_reg ^ dat;
        end

        // Actualización del CRC
        for (int i = 0; i < 8; i++) begin
            if (crc_reg[31] == 1'b1) begin
                crc_reg = {crc_reg[30:0], crc_reg[29:0] ^ 32'hEDB88320};
            end else begin
                crc_reg = {crc_reg[30:0], crc_reg[29:0]};
            end

            dat = {dat[7:0], dat[31:8]};
        end

        // Verificar si el residuo es cero
        if (crc_reg == 32'h00000000) begin
            residuo_ok <= 1'b1;
        end else begin
            residuo_ok <= 1'b0;
        end

        crc <= crc_reg;
    end

endmodule
