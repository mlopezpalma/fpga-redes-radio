// Módulo del receptor USB PID
module usb_pid(
    input clk,
    input rst,
    input dp_i,
    input dn_i,
    output rx_val,
    output [7:0] rx_dato,
    output reg rx_fin,
    output reg rx_crc16_ok,
    output reg rx_crc5_ok,
    output reg rx_err,
    output reg rx_pid_ok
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
        .rx_dato(rx_dato)
    );

    // Comprobación del PID
    reg [15:0] pid;
    assign pid = {rx_dato[7], rx_dato[6], rx_dato[5], rx_dato[4], 8'd0, 8'd0, 8'd0, 8'd0};

    // Comprobación del PID
    reg [15:0] pid_complemento;
    assign pid_complemento = ~pid & 16'hF;

    // Salida rx_pid_ok
    assign rx_pid_ok = (pid[3:0] == pid_complemento[3:0]);

endmodule

// Módulo del receptor USB línea (23a)
module usb_linea(
    input clk,
    input rst,
    input dp_i,
    input dn_i,
    output reg rx_val,
    output [7:0] rx_dato
);

    // Registros para el receptor
    reg [15:0] dato;
    reg fin;

    // Comportamiento del receptor
    always @(posedge clk) begin
        if (rst)
            dato <= 16'd0;
        else begin
            if (dp_i && !dn_i) begin
                rx_val <= 1'b1;
                dato[7:0] <= {8'h00, 8'h00};
            end
            else if (!dp_i && dn_i) begin
                rx_val <= 1'b1;
                dato[15:8] <= dato[7:0];
                dato[7:0] <= {8'h00, 8'h00};
            end
        end

        // Comportamiento del receptor cuando el fin es alcanzado
        if (fin) begin
            rx_val <= 1'b0;
            rx_dato <= dato;
        end
    end

    // Salidas del receptor
    assign rx_crc16_ok = 1'b1;
    assign rx_crc5_ok = 1'b1;
    assign rx_err = 1'b0;

endmodule
