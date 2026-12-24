// Ejercicio 22.9: la línea USB de 23a con la comprobación del PID. Los 4 bits
// altos del PID son el complemento de los 4 bajos; rx_pid_ok acompaña a rx_fin.
module usb_pid (
    input  wire       clk,
    input  wire       rst,
    input  wire       dp_i,
    input  wire       dn_i,
    output wire       rx_val,
    output wire [7:0] rx_dato,
    output wire       rx_fin,
    output wire       rx_crc16_ok,
    output wire       rx_crc5_ok,
    output wire       rx_err,
    output reg        rx_pid_ok
);
    wire activo;
    reg  primero, pid_ok;
    usb_linea l (.clk(clk), .rst(rst), .tx_val(1'b0), .tx_dato(8'h00),
        .tx_ultimo(1'b0), .tx_crc16(1'b0), .tx_listo(), .dp_o(), .dn_o(), .oe(),
        .dp_i(dp_i), .dn_i(dn_i), .rx_val(rx_val), .rx_dato(rx_dato),
        .rx_activo(activo), .rx_fin(rx_fin), .rx_crc16_ok(rx_crc16_ok),
        .rx_crc5_ok(rx_crc5_ok), .rx_err(rx_err));
    always @(posedge clk) begin
        if (rst || !activo) primero <= 1'b1;
        if (rx_val && primero) begin            // el primer byte es el PID
            pid_ok <= (rx_dato[7:4] == ~rx_dato[3:0]);
            primero <= 1'b0;
        end
        if (rx_fin) rx_pid_ok <= pid_ok && !primero;
    end
endmodule
