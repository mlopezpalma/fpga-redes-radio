module avr #(
    parameter DEPTH = 14
) (
    input wire clk,
    input wire rst,
    input wire [111:0] msg,
    input wire largo,
    input wire val,
    output reg listo,
    output reg [7:0] dato,
    output reg dato_val,
    input wire dato_listo
);

parameter IDLE = 2'b00;
parameter SENDSTAR = 2'b01;
parameter SENDERAW = 2'b10;
parameter SENDEND = 2'b11;

reg [DEPTH-1:0] cnt;
reg [31:0] hexval;
reg [7:0] byte;
reg [15:0] idx;
reg state, next_state;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        state <= IDLE;
        listo <= 0;
        cnt <= 0;
        hexval <= 0;
        idx <= 0;
    end else begin
        state <= next_state;
        case (state)
            IDLE: begin
                if (val && largo) begin
                    listo <= 1;
                    next_state <= SENDSTAR;
                end else if (!largo) begin
                    cnt <= DEPTH - 1;
                    idx <= 0;
                    hexval <= msg >> 112;
                    next_state <= SENDERAW;
                end else begin
                    listo <= 0;
                end
            end
            SENDSTAR: begin
                dato <= 48;
                dato_val <= 1;
                next_state <= SENDEND;
            end
            SENDERAW: begin
                if (cnt == 0) begin
                    hexval <= msg >> (idx * 4 + 28);
                    idx <= idx - 1;
                    cnt <= DEPTH - 1;
                    next_state <= SENDEND;
                end else begin
                    cnt <= cnt - 1;
                end
            end
            SENDEND: begin
                byte <= hexval[7:0];
                dato <= byte;
                dato_val <= 1;
                if (idx == 0) begin
                    next_state <= SENDEND2;
                end else begin
                    next_state <= SENDERAW;
                end
            end
            SENDEND2: begin
                byte <= hexval[15:8];
                dato <= byte;
                dato_val <= 1;
                if (dato_listo) begin
                    listo <= 0;
                    next_state <= IDLE;
                end else begin
                    next_state <= SENDEND2;
                end
            end
        endcase
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        dato_val <= 0;
    end else begin
        dato_val <= dato_listo & (state != IDLE);
    end
end

endmodule
