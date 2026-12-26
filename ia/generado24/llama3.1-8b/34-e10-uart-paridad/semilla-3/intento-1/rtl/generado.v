module uart_par (
    input  wire clk, rst,
    output reg [7:0] tx_dato,
    output reg        tx_val, tx_listo, txd,
    input  wire       rxd,
    output reg [7:0] rx_dato,
    output reg        rx_val, rx_err, rx_err_par
);

parameter F_CLK = 27_000_000;
parameter BAUD = 115_200;
parameter OS = 16; // sobremuestreo x16
parameter ACC = 16;

reg [OS-1:0] cnt;
reg [7:0] rx_byte;
reg [7:0] tx_byte;
reg [7:0] banco;
reg paridad_invertida;

always @(posedge clk) begin
    if (rst) begin
        cnt <= 'b0;
        tx_dato <= 'b0;
        tx_val <= 1'b0;
        tx_listo <= 1'b0;
        txd <= 1'b0;
        rx_byte <= 'b0;
        rx_val <= 1'b0;
        rx_err <= 1'b0;
        rx_err_par <= 1'b0;
    end else begin
        // Contador de sobremuestreo
        cnt <= cnt + 1;

        // Envío de datos
        if (cnt == F_CLK / BAUD * OS - 8) begin
            tx_val <= 1'b1;
            tx_dato <= banco[7:0];
            tx_listo <= 1'b1;
        end else if (cnt == F_CLK / BAUD * OS - 1) begin
            tx_val <= 1'b0;
            tx_listo <= 1'b0;
        end

        // Recepción de datos
        if (rxd == 1'b1) begin
            rx_byte[7:0] <= {rx_byte[5:0], rxd};
            cnt <= F_CLK / BAUD * OS - 8; // Sincronización con el envío
        end else if (cnt == F_CLK / BAUD * OS - 8) begin
            rx_val <= 1'b1;
            rx_dato <= rx_byte[7:0];

            // Comprobación de paridad
            reg [7:0] bit_check = {tx_byte[7], tx_byte[6], tx_byte[5], tx_byte[4],
                                   tx_byte[3], tx_byte[2], tx_byte[1], tx_byte[0]};
            if (~bit_check parity) begin
                rx_err_par <= 1'b1;
            end else begin
                rx_err <= 1'b1;
            end

            // Comprobación de paridad invertida en el banco
            if (banco[7] == ~tx_byte[7]) begin
                rx_err_par <= 1'b1;
            end else if (banco[6] == ~tx_byte[6]) begin
                rx_err_par <= 1'b1;
            end else if (banco[5] == ~tx_byte[5]) begin
                rx_err_par <= 1'b1;
            end else if (banco[4] == ~tx_byte[4]) begin
                rx_err_par <= 1'b1;
            end else if (banco[3] == ~tx_byte[3]) begin
                rx_err_par <= 1'b1;
            end else if (banco[2] == ~tx_byte[2]) begin
                rx_err_par <= 1'b1;
            end else if (banco[1] == ~tx_byte[1]) begin
                rx_err_par <= 1'b1;
            end else if (banco[0] == ~tx_byte[0]) begin
                rx_err_par <= 1'b1;
            end

            // Generación de byte al azar con paridad invertida
            if (rand() < ACC) begin
                banco[7:0] = $random(8);
                if (banco[7] == ~tx_byte[7]) begin
                    banco[7:0] = {~banco[7], banco[6:0]};
                end else if (banco[6] == ~tx_byte[6]) begin
                    banco[7:0] = {banco[7], ~banco[6], banco[5:0]};
                end else if (banco[5] == ~tx_byte[5]) begin
                    banco[7:0] = {banco[7:2], ~banco[1], banco[0]};
                end else if (banco[4] == ~tx_byte[4]) begin
                    banco[7:0] = {banco[7:3], ~banco[2], banco[1:0]};
                end else if (banco[3] == ~tx_byte[3]) begin
                    banco[7:0] = {~banco[3], banco[7:4]};
                end else if (banco[2] == ~tx_byte[2]) begin
                    banco[7:0] = {banco[7:5], ~banco[6], banco[4:0]};
                end else if (banco[1] == ~tx_byte[1]) begin
                    banco[7:0] = {~banco[1], banco[7:2], banco[0]};
                end else if (banco[0] == ~tx_byte[0]) begin
                    banco[7:0] = {banco[7:6], ~banco[5], banco[4:0]};
                end
            end

            // Envío de byte generado
            tx_byte <= banco;
        end
    end
end

// Paridad del dato enviado
reg [7:0] paridad;
always @(tx_dato) begin
    paridad = {tx_dato[7], tx_dato[6], tx_dato[5], tx_dato[4],
               tx_dato[3], tx_dato[2], tx_dato[1], tx_dato[0]};
end

reg [7:0] bit_check;
always @(posedge clk) begin
    if (rst) begin
        bit_check <= 'b0;
    end else begin
        bit_check = {tx_byte[7], tx_byte[6], tx_byte[5], tx_byte[4],
                     tx_byte[3], tx_byte[2], tx_byte[1], tx_byte[0]};
    end
end

reg [7:0] paridad_invertida;
always @(posedge clk) begin
    if (rst) begin
        paridad_invertida <= 'b0;
    end else begin
        paridad_invertida = {tx_dato[7], ~tx_dato[6], tx_dato[5], ~tx_dato[4],
                             tx_dato[3], ~tx_dato[2], tx_dato[1], ~tx_dato[0]};
    end
end

// Verificación de paridad en el banco
reg [7:0] banco_paridad;
always @(posedge clk) begin
    if (rst) begin
        banco_paridad <= 'b0;
    end else begin
        banco_paridad = {banco[7], banco[6], banco[5], banco[4],
                         banco[3], banco[2], banco[1], banco[0]};
    end
end

// Verificación de paridad invertida en el banco
reg [7:0] banco_paridad_invertida;
always @(posedge clk) begin
    if (rst) begin
        banco_paridad_invertida <= 'b0;
    end else begin
        banco_paridad_invertida = {banco[7], ~banco[6], banco[5], ~banco[4],
                                   banco[3], ~banco[2], banco[1], ~banco[0]};
    end
end

endmodule
