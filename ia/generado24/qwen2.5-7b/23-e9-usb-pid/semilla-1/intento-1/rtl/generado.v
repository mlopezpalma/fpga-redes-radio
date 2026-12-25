module usb_pid(
    input clk,
    input rst,
    input dp_i,
    input dn_i,
    output logic rx_val,
    output logic [7:0] rx_dato,
    output logic rx_fin,
    output logic rx_crc16_ok,
    output logic rx_crc5_ok,
    output logic rx_err,
    output logic rx_pid_ok
);

    import usb_linea_23a::*;

    localparam PER = 20834;

    logic [7:0] data_reg;
    logic [15:0] crc16_reg;
    logic [4:0] pid_reg;
    logic fin_reg;
    logic rx_val_reg;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            rx_val <= 0;
            rx_dato <= 8'b0;
            rx_fin <= 0;
            rx_crc16_ok <= 0;
            rx_crc5_ok <= 0;
            rx_err <= 0;
            rx_pid_ok <= 0;
        end else begin
            if (rx_val_reg) begin
                // Handle the received data here.
                // For simplicity, we assume that the PID check is done after receiving the first byte.
                pid_reg <= data_reg[7:4];
                fin_reg <= 1'b1;
                rx_pid_ok <= (pid_reg == ~data_reg[3:0]);
            end else if (rx_val) begin
                // Process received data and update registers.
                data_reg <= {dp_i, dn_i};
                crc16_reg <= crc16_reg; // Placeholder for CRC processing.
                fin_reg <= 0;
                rx_val_reg <= 1;
            end else begin
                pid_reg <= 5'b0;
                fin_reg <= 0;
                rx_pid_ok <= 0;
            end
        end
    end

endmodule
