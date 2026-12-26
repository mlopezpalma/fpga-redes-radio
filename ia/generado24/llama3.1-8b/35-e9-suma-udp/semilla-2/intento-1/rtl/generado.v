module udp_tx_suma(
    input  wire clk,
    input  wire rst,

    // Parámetros de configuración
    parameter LONG = 16'd1024,  // Tamaño de la memoria (longitud de trama)
    parameter AW = 10'd3,       // Ancho de palabra de la memoria

    // Direcciones MAC y IP
    input  wire [47:0] MAC_DST,
    input  wire [47:0] MAC_SRC,
    input  wire [31:0] IP_SRC,
    input  wire [31:0] IP_DST,

    // Puerto fuente y destino
    input  wire [15:0] PUERTO_SRC,
    input  wire [15:0] PUERTO_DST,

    // TTL (Tiempo de Vida)
    input  wire [7:0] TTL,

    // Puertos de control
    output wire escribe,
    output wire dir,           // Dirección de escritura (0: carga, 1: cabecera UDP)
    output reg dato,          // Dato a escribir en la memoria
    output reg envia,         // Solicitud de transmisión de trama
    output wire ocupado,      // Indicador de ocupación de la memoria
    input  wire txd,          // Indicador de transmisión en curso
    input  wire tx_en,        // Habilita la transmisión

    // Suma UDP (pseudocabecera, cabecera UDP y carga)
    output reg [16:0] suma_udp
);

// Módulo de memoria RAM
reg [AW-1:0] ram [LONG-1:0];

initial begin
    for (int i = 0; i < LONG; i++) begin
        ram[i] = 'b0;
    end
end

always @(posedge clk) begin
    if (rst) begin
        envia <= 'b0;
        suma_udp <= 'b0;
    end else begin
        // Acceso a la memoria RAM
        case (dir)
            1'b0: begin
                dato <= ram[escribe];
                escribe <= escribe + 1'd1;
            end
            1'b1: begin
                dato <= {16'h4500, PUERTO_SRC, PUERTO_DST, 16'h0000, TTL, IP_SRC, IP_DST, MAC_SRC[47:32], MAC_SRC[31:16], MAC_SRC[15:0]};
                envia <= 'b1;
            end
        endcase

        // Cálculo de la suma UDP (pseudocabecera + cabecera UDP + carga)
        if (envia) begin
            case (dir)
                1'b0: begin
                    suma_udp <= ram[escribe] ^ suma_udp; // Combinar la carga con la suma acumulada
                end
                1'b1: begin
                    suma_udp <= {16'h4500, PUERTO_SRC, PUERTO_DST, 16'h0000, TTL, IP_SRC, IP_DST, MAC_SRC[47:32], MAC_SRC[31:16], MAC_SRC[15:0]} ^ suma_udp; // Combinar la cabecera UDP con la suma acumulada
                end
            endcase

            // Transmitir 0xFFFF si sale 0x0000 en la suma UDP
            if (suma_udp == 16'h0000) begin
                envia <= 'b1;
                suma_udp <= 16'hFFFF;
            end
        end
    end
end

// Indicador de ocupación de la memoria
assign ocupado = escribe >= LONG;

// Puertos de control
assign txd = tx_en && envia;

endmodule
