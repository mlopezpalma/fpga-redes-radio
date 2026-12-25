module comprueba_fcs(
    input clk,
    input rst,
    output [7:0] rxd,
    output rx_dv
);

// Registro del CRC-32
reg [31:0] crc;

// Contador de tramas
reg [9:0] trama_cnt;

// Indicador de error en la trama actual
reg error_trama;

wire [7:0] rxd_in;
wire rx_dv_in;

always @(posedge clk) begin
    if (rst) begin
        crc <= 32'd0;
        trama_cnt <= 10'd0;
        error_trama <= 1'b0;
    end else begin
        // Preámbulo y SFD
        if (rx_dv_in && rxd_in[7:0] == 8'd101 & rxd_in[15:8] == 8'd108) begin
            crc <= 32'd0;
            trama_cnt <= 10'd0;
            error_trama <= 1'b0;
        end

        // CRC-32 de Ethernet
        if (rx_dv_in && rxd_in[7:0] != 8'd101 & rxd_in[15:8] != 8'd108) begin
            crc <= crc ^ ((rxd_in[7:0] << 24) | (rxd_in[23:16]) | (rxd_in[31:24]));
        end

        // Verificar CRC al final de la trama
        if (!rx_dv_in && crc != 32'd43717391) begin
            error_trama <= 1'b1;
        end else if (!rx_dv_in && crc == 32'd43717391) begin
            rxd <= 8'd0;
            rx_dv <= 1'b1;
            trama_cnt <= trama_cnt + 10'd1;
        end

        // Contador de tramas
        if (trama_cnt >= 200) begin
            $finish;
        end
    end
end

// Generar bits aleatorios para la trama
reg [7:0] bits_aleatorios;

always @(posedge clk) begin
    if (rst) begin
        bits_aleatorios <= 8'd0;
    end else begin
        // Cambiar bits de la trama con probabilidad del 50%
        for (int i = 0; i < 35; i++) begin
            if ($random % 2 == 1) begin
                bits_aleatorios[i] <= $random;
            end
        end
    end
end

// Generar trama con bits aleatorios
reg [31:0] trama;

always @(posedge clk) begin
    if (rst) begin
        trama <= 32'd0;
    end else begin
        // Agregar preámbulo y SFD a la trama
        trama[7:0] <= 8'd101;
        trama[15:8] <= 8'd108;

        // Agregar bits aleatorios a la trama
        for (int i = 16; i < 35; i++) begin
            trama[i] <= bits_aleatorios[(i-16) % 8];
        end

        // Enviar trama
        if (!error_trama && trama_cnt < 200) begin
            $display("Enviando trama %d con CRC %h", trama_cnt, crc);
            rxd_in <= (rx_dv_in) ? trama[7:0] : 8'd0;
            rx_dv_in <= 1'b1;

            // Esperar a que la trama sea procesada
            #10;
            rx_dv_in <= 1'b0;
        end
    end
end

// Módulo de salida para el GMII
assign rxd = (rx_dv) ? 8'd0 : rxd_in;
assign rx_dv = rx_dv_in;

endmodule
