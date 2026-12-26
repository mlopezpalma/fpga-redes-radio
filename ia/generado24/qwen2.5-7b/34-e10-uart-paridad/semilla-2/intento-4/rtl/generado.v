module uart_par #(parameter F_CLK = 27_000_000, BAUD = 115_200, OS = 16, ACC = 16) (
    input wire clk,
    input wire rst,
    input wire [7:0] tx_dato,
    input wire tx_val,
    output reg txd,
    output reg [7:0] rx_dato,
    output reg rx_val,
    output reg rx_listo,
    input wire rxd,
    output reg rx_err,
    output reg rx_err_par
);

    parameter BAUD_TICK = F_CLK / (BAUD * OS);
    localparam TxBufSize = ACC + 1;

    reg [TxBufSize-1:0] txbuff;
    integer txbpos, txbsize;

    reg [7:0] rxdata;
    reg rxvalid, rxparity;
    reg rxdedge;
    reg [3:0] rxcnt;
    reg rxerr, rxerr_par;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            txbpos <= 0;
            txbsize <= 0;
            txd <= 1'b1;
            rxvalid <= 0;
            rxparity <= 0;
            rxdedge <= 0;
            rxcnt <= 4'd0;
            rxerr <= 0;
            rxerr_par <= 0;
        end else begin
            if (tx_val) begin
                txbuff[txbpos] = tx_dato;
                txbsize++;
                txbpos = (txbpos + 1) % TxBufSize;
            end

            rxdedge <= 0;

            case (rxcnt)
                4'd0: begin
                    if (!rxd) begin
                        rxcnt <= 4'd1;
                        rxparity <= rxd;
                        rxdedge <= 1;
                    end
                end
                4'd1: begin
                    if (!rxd) begin
                        rxcnt <= 4'd2;
                        rxerr <= 1;
                    end else begin
                        rxcnt <= 4'd0;
                    end
                end
                4'd2: begin
                    if (rxd ^ rxparity) begin
                        rxerr_par <= 1;
                    end
                    rxcnt <= 4'd3;
                end
                4'd3: begin
                    if (!rxd)
                        rxcnt <= 4'd0;
                end
            endcase

            if (txbsize > 0) begin
                txd <= txbuff[txbpos];
                if (txbpos == txbsize - 1)
                    txd <= 1'b0;
            end else
                txd <= 1'b1;

            if (rxdedge && rxvalid) begin
                reg [7:0] rec_data;
                rec_data[7:0] = rxd ^ {4{rxparity}};
                if (!rxerr && !rxerr_par)
                    rx_dato <= rec_data;
                rx_val <= 1;
                rx_listo <= 1;
            end else begin
                rx_val <= 0;
                rx_listo <= 0;
            end

            if (txbsize == TxBufSize) begin
                rxvalid <= 1;
                txbsize <= 0;
            end
        end
    end

endmodule
