module usb_pid(
    input clk,
    input rst,
    input [1:0] dp_i,
    input dn_i,
    output reg rx_val,
    output reg [7:0] rx_dato,
    output reg rx_fin,
    output reg rx_crc16_ok,
    output reg rx_crc5_ok,
    output reg rx_err,
    output reg rx_pid_ok
);

// Instancia del módulo usb_linea
usb_linea linea(
    .clk(clk),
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

// Compara el PID recibido con su complemento
reg [7:0] pid_complemento;
always @(posedge clk) begin
    if (rst) pid_complemento <= 8'b0;
    else pid_complemento <= ~rx_dato[3:0];
end

// Almacena el valor de rx_pid_ok en el ciclo anterior
reg prev_rx_pid_ok;
always @(posedge clk) begin
    if (rst) prev_rx_pid_ok <= 1'b0;
    else prev_rx_pid_ok <= rx_fin & (pid_complemento == rx_dato[7:4]);
end

// Utiliza el valor de prev_rx_pid_ok en la siguiente iteración
assign rx_pid_ok = prev_rx_pid_ok;

endmodule
