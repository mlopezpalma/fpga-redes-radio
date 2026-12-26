module usb_pid (
    input wire clk,
    input wire rst,
    input wire dp_i,
    input wire dn_i,
    output reg rx_val,
    output reg [7:0] rx_dato,
    output reg rx_fin,
    output reg rx_crc16_ok,
    output reg rx_crc5_ok,
    output reg rx_err,
    output reg rx_pid_ok
);

    parameter PERIOD = 20834;
    wire dp, dn;

    // USB Linea module (23a)
    usb_linea #(
        .PER(PERIOD)
    ) u_usb_linea (
        .clk(clk),
        .rst(rst),
        .dp(dp_i & ~dn_i),
        .dn(dn_i & ~dp_i),
        .dp(dp),
        .dn(dn),
        .rx_val(),
        .rx_dato(),
        .rx_fin(),
        .rx_crc16_ok(),
        .rx_crc5_ok(),
        .rx_err()
    );

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            rx_val <= 0;
            rx_dato <= 8'b0;
            rx_fin <= 0;
            rx_crc16_ok <= 0;
            rx_crc5_ok <= 0;
            rx_err <= 0;
            rx_pid_ok <= 0;
        end else begin
            if (u_usb_linea.rx_val) begin
                rx_dato <= u_usb_linea.rx_dato;
                rx_fin <= u_usb_linea.rx_fin;
                rx_crc16_ok <= u_usb_linea.rx_crc16_ok;
                rx_crc5_ok <= u_usb_linea.rx_crc5_ok;
                rx_err <= u_usb_linea.rx_err;

                if (rx_fin && (u_usb_linea.rx_dato[28:31] == ~u_usb_linea.rx_dato[0:3])) begin
                    rx_pid_ok <= 1;
                end else begin
                    rx_pid_ok <= 0;
                end
            end
        end
    end

endmodule
