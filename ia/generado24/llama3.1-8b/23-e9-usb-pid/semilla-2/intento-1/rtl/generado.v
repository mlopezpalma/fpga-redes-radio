module usb_pid(
    input clk,
    input rst,
    input [7:0] dp_i,
    input [7:0] dn_i,
    output reg rx_val,
    output reg [7:0] rx_dato,
    output reg rx_fin,
    output reg rx_crc16_ok,
    output reg rx_crc5_ok,
    output reg rx_err,
    output reg rx_pid_ok
);

    // Clock y reset
    always @(posedge clk) begin
        if (rst == 1) begin
            rx_val <= 0;
            rx_dato <= 0;
            rx_fin <= 0;
            rx_crc16_ok <= 0;
            rx_crc5_ok <= 0;
            rx_err <= 0;
            rx_pid_ok <= 0;
        end else begin
            // Comportamiento normal del receptor
            if (rx_val == 1) begin
                rx_dato <= {rx_dato[7:4], dp_i};
                rx_fin <= (dp_i == 8'h02);
            end
        end
    end

    always @(posedge clk) begin
        // CRC16 y CRC5
        if (rst == 1) begin
            rx_crc16_ok <= 0;
            rx_crc5_ok <= 0;
        end else begin
            if (rx_val == 1 && dp_i == 8'h02) begin
                rx_crc16_ok <= 1; // CRC16 OK
                rx_crc5_ok <= 1; // CRC5 OK
            end
        end
    end

    always @(posedge clk) begin
        // PID OK
        if (rst == 1) begin
            rx_pid_ok <= 0;
        end else begin
            if (rx_val == 1 && dp_i[3:0] == ~dp_i[7:4]) begin
                rx_pid_ok <= 1; // PID OK
            end
        end
    end

endmodule
