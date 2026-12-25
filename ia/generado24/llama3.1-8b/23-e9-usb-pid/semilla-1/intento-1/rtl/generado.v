// Módulo del receptor USB PID
module usb_pid(
    input clk,
    input rst,
    input dp_i,
    input dn_i,
    output rx_val,
    output [7:0] rx_dato,
    output rx_fin,
    output rx_crc16_ok,
    output rx_crc5_ok,
    output rx_err,
    output rx_pid_ok
);

    // Módulo del receptor USB línea (23a)
    wire clk_1x;
    assign clk_1x = clk;

    usb_linea #(.CLK_PER(20834), .NIVELES(M.NIVELES)) inst_usb_linea(
        .clk(clk_1x),
        .rst(rst),
        .dp_i(dp_i),
        .dn_i(dn_i),
        .rx_val(rx_val),
        .rx_dato(rx_dato),
        .rx_fin(rx_fin),
        .rx_crc16_ok(rx_crc16_ok),
        .rx_crc5_ok(rx_crc5_ok),
        .rx_err(rx_err)
    );

    // Comprobación del PID
    reg [15:0] pid;
    assign pid = {rx_dato[7], rx_dato[6], rx_dato[5], rx_dato[4], 8'd0, 8'd0, 8'd0, 8'd0};

    // Comprobación del PID
    reg [15:0] pid_complemento;
    assign pid_complemento = ~pid & 16'hF;

    // Salida rx_pid_ok
    assign rx_pid_ok = (pid[15:12] == pid_complemento[15:12]);

endmodule
