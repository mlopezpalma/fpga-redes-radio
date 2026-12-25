module udp_tx_suma #(parameter LONG = 128, AW = 32, REG_RAM = 4096, MAC_DST = 6, MAC_SRC = 6, IP_SRC = 4, IP_DST = 4, PUERTO_SRC = 16, PUERTO_DST = 16, TTL = 8) (
    input clk,
    input rst,
    input escribe,
    input [AW-1:0] dir,
    input [LONG-1:0] dato,
    output reg envia,
    output reg ocupado,
    output reg [15:0] txd,
    output reg tx_en
);

    // Pseudocabecera UDP
    reg [15:0] pseudohdr_sum = 16'h0000;
    
    // Suma de la carga en complemento a 1
    wire [15:0] sum_carga;
    assign sum_carga = dato[15] ? ~dato + 1 : -dato;

    // Suma acumulada
    reg [31:0] suma_acumulada = 32'h0000_0000;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            envia <= 0;
            ocupado <= 0;
            txd <= 16'h0000;
            tx_en <= 0;
            suma_acumulada <= 32'b0;
        end else if (escribe && dir < REG_RAM) begin
            // Acumula la suma de la carga
            suma_acumulada <= suma_acumulada + sum_carga;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pseudohdr_sum <= 16'h0000;
        end else if (~escribe && dir == REG_RAM-1) begin
            // Combina la suma acumulada con la parte constante de la pseudocabecera
            pseudohdr_sum <= {suma_acumulada[15:0], 16'b0};
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            envia <= 0;
            ocupado <= 0;
            txd <= 16'h0000;
            tx_en <= 0;
        end else if (~escribe && dir == REG_RAM-1 && pseudohdr_sum != 16'h0000) begin
            // Transmite 0xFFFF si la suma sale 0x0000
            txd <= (pseudohdr_sum == 16'h0000) ? 16'hFFFF : pseudohdr_sum;
            envia <= 1;
            ocupado <= 1;
            tx_en <= 1;
        end else if (~escribe && dir < REG_RAM-1) begin
            txd <= 16'h0000;
            envia <= 0;
            ocupado <= 0;
            tx_en <= 0;
        end
    end

endmodule
