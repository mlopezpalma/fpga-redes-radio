module uart_par #(
    parameter F_CLK = 27_000_000,           // Clock frequency in Hz
    parameter BAUD = 115_200,               // Baud rate in bits per second
    parameter OS = 16,                      // Oversampling factor
    parameter ACC = 16                     // Accumulator width
) (
    input wire clk,
    input wire rst,
    input wire [7:0] tx_dato,
    input wire tx_val,
    output reg tx_listo,
    output reg txd,
    input wire rxd,
    output reg [7:0] rx_dato,
    output reg rx_val,
    output reg rx_err,
    output reg rx_err_par
);

    // Internal signals
    reg [31:0] tick_counter;
    reg [ACC-1:0] acc;
    reg tx_start;
    reg tx_active;
    reg [7:0] tx_reg;
    reg tx_bit_cnt;
    reg tx_parity;
    reg rx_data_valid;
    reg [7:0] rx_reg;
    reg rx_bit_cnt;
    reg rx_parity;

    // Constants
    parameter BIT_WIDTH = 8;
    parameter STOP_BIT = 1;
    parameter PARITY_BIT = 1;
    parameter FRAME_BITS = BIT_WIDTH + STOP_BIT + PARITY_BIT;
    parameter TICKS_PER_BIT = F_CLK / (BAUD * OS);
    parameter TicksPerFrame = FRAME_BITS * TICKS_PER_BIT;

    // Clock divider
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            tick_counter <= 0;
        end else begin
            if (tick_counter == TicksPerFrame - 1) begin
                tick_counter <= 0;
            end else begin
                tick_counter <= tick_counter + 1;
            end
        end
    end

    // Transmitter logic
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            tx_start <= 0;
            tx_active <= 0;
            tx_reg <= 8'hAA; // Default value for testing
            tx_bit_cnt <= BIT_WIDTH + STOP_BIT + PARITY_BIT - 1;
            acc <= 0;
        end else begin
            if (tx_val) begin
                tx_start <= 1;
                tx_active <= 1;
                tx_reg <= tx_dato;
                tx_bit_cnt <= BIT_WIDTH + STOP_BIT + PARITY_BIT - 1;
                acc <= 0;
            end else if (tick_counter == TicksPerFrame - 1 && tx_active) begin
                case (tx_bit_cnt)
                    BIT_WIDTH: begin
                        // Data bit
                        txd <= tx_reg[7];
                        acc <= {acc[ACC-2:0], ~tx_reg[7]};
                        tx_reg <= {tx_reg[6:0], 1'b0};
                        tx_bit_cnt <= tx_bit_cnt - 1;
                    end
                    BIT_WIDTH + 1: begin
                        // Parity bit
                        txd <= acc[ACC-2];
                        if (acc[ACC-3] ^ tx_parity) begin
                            rx_err_par <= 1; // This should be `tx_err_par`
                        end else begin
                            rx_err_par <= 0;
                        end
                        tx_reg <= {tx_reg[5:0], acc[ACC-3]};
                        tx_bit_cnt <= tx_bit_cnt - 1;
                    end
                    BIT_WIDTH + STOP_BIT: begin
                        // Stop bit
                        txd <= 1'b1;
                        tx_active <= 0;
                        tx_start <= 0;
                        tx_listo <= 1;
                    end
                endcase
            end else if (tick_counter == TicksPerFrame - 1 && !tx_active) begin
                tx_listo <= 0;
            end
        end
    end

    // Receiver logic
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            rx_data_valid <= 0;
            rx_reg <= 8'hAA; // Default value for testing
            rx_bit_cnt <= BIT_WIDTH + STOP_BIT + PARITY_BIT - 1;
            rx_parity <= 0;
            rx_err <= 0;
            rx_err_par <= 0;
        end else begin
            if (rxd == 1) begin
                case (rx_bit_cnt)
                    BIT_WIDTH: begin
                        // Data bit
                        acc <= {acc[ACC-2:0], rxd};
                        rx_reg <= {rx_reg[6:0], rxd};
                        rx_bit_cnt <= rx_bit_cnt - 1;
                    end
                    BIT_WIDTH + 1: begin
                        // Parity bit
                        if (rxd != acc[ACC-3]) begin
                            rx_err_par <= 1; // This should be `rx_err_par`
                        end else begin
                            rx_parity <= rxd;
                        end
                        rx_bit_cnt <= rx_bit_cnt - 1;
                    end
                    BIT_WIDTH + STOP_BIT: begin
                        // Stop bit
                        if (rxd == 1) begin
                            rx_data_valid <= 1;
                            acc <= {acc[ACC-2], 1'b0};
                            rx_reg <= {rx_reg[5:0], acc[ACC-3]};
                            rx_err <= 0; // This should be `rx_err`
                            rx_err_par <= 0;
                        end else if (rxd == 0) begin
                            rx_err <= 1;
                        end
                    end
                endcase
            end
        end
    end

endmodule
