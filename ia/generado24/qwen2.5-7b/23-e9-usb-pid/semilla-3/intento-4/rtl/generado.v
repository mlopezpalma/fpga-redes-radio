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
    localparam CLK_PERIOD = 4; // 48 MHz

    wire dp, dn;
    usb_linea #(.PERIOD(PERIOD)) u_usb_linea (
        .clk(clk),
        .rst(rst),
        .dp_i(dp),
        .dn_i(dn),
        .rx_val(rx_val),
        .rx_dato(rx_dato),
        .rx_fin(rx_fin),
        .rx_crc16_ok(rx_crc16_ok),
        .rx_crc5_ok(rx_crc5_ok),
        .rx_err(rx_err)
    );

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            rx_pid_ok <= 0;
        end else if (rx_fin && !rx_err) begin
            rx_pid_ok <= (rx_dato[11:8] == ~rx_dato[7:4]);
        end
    end

endmodule
