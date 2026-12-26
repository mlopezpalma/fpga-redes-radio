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

reg [31:0] datos;
reg [15:0] crc16, crc5;
reg pid_ok;
reg fin;

always @(posedge clk) begin
    if (rst == 1) begin
        rx_val <= 0;
        rx_dato <= 0;
        rx_fin <= 0;
        rx_crc16_ok <= 0;
        rx_crc5_ok <= 0;
        rx_err <= 0;
        rx_pid_ok <= 0;
        datos <= 0;
        crc16 <= 0;
        crc5 <= 0;
        pid_ok <= 0;
        fin <= 0;
    end else begin
        // Lectura de los datos de la línea USB
        if (dp_i == 8'h02) begin
            rx_val <= 1;
            datos[7:4] <= dp_i;
            crc16 <= {crc16[13:0], dp_i};
            crc5 <= {crc5[3:0], dp_i};
            fin <= 1;
        end else if (fin == 1 && dp_i != 8'h02) begin
            rx_val <= 1;
            datos[3:0] <= dp_i;
            crc16 <= {crc16, dp_i};
            crc5 <= {crc5, dp_i};
            fin <= 0;
        end else if (fin == 1 && dp_i == 8'h02) begin
            rx_val <= 1;
            datos[31:28] <= dp_i;
            pid_ok <= (dp_i[3:0] == ~dp_i[7:4]);
            rx_crc16_ok <= crc16 == 16'h5555;
            rx_crc5_ok <= crc5 == 5'h07;
            rx_fin <= 1;
        end
    end

    // Comportamiento del receptor
    always @(posedge clk) begin
        if (rst == 1) begin
            rx_err <= 0;
            rx_pid_ok <= 0;
        end else begin
            if (rx_val == 1 && fin == 1) begin
                rx_dato <= datos;
                rx_err <= ~pid_ok & ~(rx_crc16_ok | rx_crc5_ok);
                rx_pid_ok <= pid_ok;
            end
        end
    end

endmodule
