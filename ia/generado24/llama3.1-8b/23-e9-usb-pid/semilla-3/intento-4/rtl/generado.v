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

// Almacena la condición rx_pid_ok en una variable de registro
reg [1:0] pid_ok_reg;
always @(posedge clk) begin
    if (rst) pid_ok_reg <= 2'b00;
    else begin
        if (rx_fin) begin
            if (pid_complemento == rx_dato[7:4]) begin
                pid_ok_reg <= 2'b01;
            end
            else begin
                pid_ok_reg <= 2'b00;
            end
        end
        else begin
            pid_ok_reg <= 2'b00;
        end
    end
end

// Utiliza la variable de registro para evaluar la condición rx_pid_ok
assign rx_pid_ok = pid_ok_reg[0];

endmodule
