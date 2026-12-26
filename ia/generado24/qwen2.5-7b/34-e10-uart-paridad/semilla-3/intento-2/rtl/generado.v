module uart_par #(parameter F_CLK=27_000_000, BAUD=115_200, OS=16, ACC=16) (
    input wire clk,
    input wire rst,
    input wire [7:0] tx_dato,
    input wire tx_val,
    output reg txd,
    input wire rxd,
    output reg [7:0] rx_dato,
    output reg rx_val,
    output reg rx_err,
    output reg rx_err_par
);

localparam F_BAUD = F_CLK / (BAUD * OS);
localparam T_XMIT = F_BAUD;
localparam T_RX = 16 * F_BAUD;

reg [7:0] tx_reg;
reg [8:0] rx_reg;
reg parity;
reg rx_state, rx_err_flag, rx_parity_flag;
reg [3:0] rx_count;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        txd <= 1'b1;
        tx_reg <= 8'b0;
        rx_state <= 1'b0;
        rx_reg <= 9'b0;
        parity <= 1'b0;
        rx_err_flag <= 1'b0;
        rx_parity_flag <= 1'b0;
        rx_count <= 4'd0;
    end else begin
        case (rx_state)
            1'b0: begin
                if (rxd == 1) begin
                    rx_state <= 1'b1;
                end
            end
            1'b1: begin
                rx_reg[8] <= rxd;
                if (rx_count < T_RX) begin
                    rx_count <= rx_count + 1;
                end else begin
                    rx_state <= 1'b0;
                    if (rxd != 1) begin
                        rx_err_flag <= 1'b1;
                    end else begin
                        // Parity check
                        parity = ^(tx_dato[7:0]);
                        if (rx_reg[8] != parity) begin
                            rx_parity_flag <= 1'b1;
                        end
                        // Valid byte received
                        if (!rx_err_flag && !rx_parity_flag) begin
                            rx_dato <= rx_reg[7:0];
                            rx_val <= 1'b1;
                            rx_err <= 1'b0;
                            rx_err_par <= 1'b0;
                        end else begin
                            rx_dato <= 8'b0;
                            rx_val <= 1'b0;
                            if (rx_err_flag) begin
                                rx_err <= 1'b1;
                            end else if (rx_parity_flag) begin
                                rx_err <= 1'b0;
                                rx_err_par <= 1'b1;
                            end
                        end
                    end
                end
            end
        endcase
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        txd <= 1'b1;
    end else begin
        if (tx_val && !tx_reg[8]) begin
            tx_reg <= {parity, tx_dato};
            txd <= 1'b0;
        end else if (!tx_reg[8] && rxd == 1) begin
            // Start bit
            txd <= 1'b0;
        end else if (rxd == 1) begin
            // Data bits
            txd <= tx_reg[9 -: 1];
        end else if (rx_count >= T_RX - 1 && !tx_reg[8]) begin
            // Stop bit
            txd <= 1'b1;
            tx_reg <= {parity, tx_dato};
        end
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        rx_count <= 4'd0;
    end else begin
        if (rx_state == 1'b1 && rxd != 1) begin
            rx_err_flag <= 1'b1;
        end
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        rx_parity_flag <= 1'b0;
    end else begin
        if (rx_state == 1'b1 && rxd != 1) begin
            // Parity check
            if (rx_reg[8] != parity) begin
                rx_parity_flag <= 1'b1;
            end
        end
    end
end

endmodule
