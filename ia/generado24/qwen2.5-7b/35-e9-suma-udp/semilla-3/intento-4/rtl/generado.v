module udp_tx_suma #(
    parameter LONG = 16,
    parameter AW = 8,
    parameter REG_RAM = 256,
    parameter MAC_DST = 48,
    parameter MAC_SRC = 48,
    parameter IP_SRC = 32,
    parameter IP_DST = 32,
    parameter PUERTO_SRC = 16,
    parameter PUERTO_DST = 16,
    parameter TTL = 8
) (
    input wire clk, rst,
    input wire escribe,
    input wire [AW-1:0] dir,
    input wire [LONG-1:0] dato,
    output reg envia,
    output reg ocupado,
    output reg [LONG-1:0] txd,
    output reg tx_en
);

    localparam UDP_HDR_LEN = 8;
    localparam UDP_CSUM_OFF = 6;
    localparam UDP_CSUM_SIZE = 2;

    reg [UDP_CSUM_SIZE-1:0] csum_acc;
    reg [UDP_CSUM_SIZE-1:0] csum_const;
    wire [UDP_CSUM_SIZE-1:0] csum_final;

    // Suma de la carga en complemento a 1
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            csum_acc <= {UDP_CSUM_SIZE{1'b0}};
        end else if (escribe && dir < REG_RAM) begin
            csum_acc <= csum_acc + dato;
        end
    end

    // Constante de la suma UDP
    always_comb begin
        csum_const = 16'hFFFF - {UDP_CSUM_SIZE{1'b0}};
    end

    // Combina el acumulado con la constante y obtiene la suma final
    assign csum_final = (csum_acc == 0) ? csum_const : (csum_acc > 0) ? 16'hFFFF - csum_acc : csum_acc;

    // Envía el paquete cuando se completa la escritura de la memoria y combina con la suma final
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            envia <= 0;
            ocupado <= 0;
            txd <= {MAC_DST, MAC_SRC, IP_DST, IP_SRC, PUERTO_DST, PUERTO_SRC, TTL, csum_final};
            tx_en <= 0;
        end else if (dir == REG_RAM - 1) begin
            envia <= 1;
            ocupado <= 1;
            txd <= {MAC_DST, MAC_SRC, IP_DST, IP_SRC, PUERTO_DST, PUERTO_SRC, TTL, csum_final};
            tx_en <= 1;
        end else if (dir < REG_RAM - UDP_HDR_LEN) begin
            envia <= 0;
            ocupado <= 0;
            txd <= {MAC_DST, MAC_SRC, IP_DST, IP_SRC, PUERTO_DST, PUERTO_SRC, TTL, csum_final};
            tx_en <= 1;
        end else if (dir == REG_RAM - UDP_HDR_LEN + UDP_CSUM_OFF) begin
            envia <= 0;
            ocupado <= 0;
            txd <= {16'b0, 16'b0, 16'b0, 16'b0, csum_final[15:8], csum_final[7:0]};
            tx_en <= 1;
        end else begin
            envia <= 0;
            ocupado <= 0;
            txd <= {MAC_DST, MAC_SRC, IP_DST, IP_SRC, PUERTO_DST, PUERTO_SRC, TTL, csum_final};
            tx_en <= 1;
        end
    end

endmodule
