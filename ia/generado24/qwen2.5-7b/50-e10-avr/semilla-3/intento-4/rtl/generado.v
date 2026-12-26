module avr (
    input clk,
    input rst,
    input [111:0] msg,
    input [7:0] largo,
    input val,
    output reg listo,
    output reg [7:0] dato,
    output reg dato_val,
    input dato_listo
);

reg [23:0] state;
parameter IDLE = 0, SEND_STAR = 1, SEND_DATA = 2, SEND_SEMICOLON = 3, SEND_LINE_FEED = 4;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        state <= IDLE;
        listo <= 1'b0;
        dato_val <= 1'b0;
    end else begin
        case (state)
            IDLE: begin
                if (val) begin
                    state <= SEND_STAR;
                    dato <= 8'h2A; // '*'
                    dato_val <= 1'b1;
                end else begin
                    listo <= 1'b0;
                end
            end
            SEND_STAR: begin
                dato <= 8'h2A; // '*'
                dato_val <= 1'b1;
                state <= SEND_DATA;
            end
            SEND_DATA: begin
                if (largo == 8'h0) begin
                    if ((msg >> 112) < 8'h14) begin
                        dato <= {4'b0, msg[23:0]};
                    end else begin
                        dato <= {4'b0, msg[27:3]};
                    end
                end else begin
                    if (largo == 8'h1) begin
                        dato <= {msg[55:32], 8'b0};
                    end else begin
                        if ((msg >> 96) < 8'h14) begin
                            dato <= {4'b0, msg[47:32]};
                        end else begin
                            dato <= {4'b0, msg[51:32]};
                        end
                    end
                end
                dato_val <= 1'b1;
                if (largo != 8'h0) begin
                    state <= SEND_DATA + 1;
                end else if (msg < 8'h100000000) begin
                    state <= SEND_SEMICOLON;
                end else begin
                    state <= SEND_LINE_FEED;
                end
            end
            SEND_SEMICOLON: begin
                dato <= 8'h3B; // ';'
                dato_val <= 1'b1;
                state <= SEND_LINE_FEED;
            end
            SEND_LINE_FEED: begin
                dato <= 8'h0A; // '\n'
                dato_val <= 1'b1;
                listo <= 1'b1;
                state <= IDLE;
            end
        endcase
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        dato_listo <= 1'b0;
    end else if (dato_val && !dato_listo) begin
        dato_listo <= 1'b1;
    end else if (!dato_val && dato_listo) begin
        dato_listo <= 1'b0;
    end
end

endmodule
