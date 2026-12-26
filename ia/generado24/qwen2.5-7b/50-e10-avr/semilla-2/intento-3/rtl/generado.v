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

parameter IDLE = 3'b000, INIT = 3'b001, SEND_STAR = 3'b010, SEND_DATA = 3'b011, END_LINE = 3'b100;

reg [2:0] state;
reg [7:0] data_reg;
reg [28:0] hex_data_reg;
reg [4:0] byte_index;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        state <= IDLE;
        listo <= 1'b0;
        dato <= 8'h00;
        dato_val <= 1'b0;
        byte_index <= 5'b00000;
    end else begin
        case (state)
            IDLE: begin
                if (val) begin
                    state <= INIT;
                end
            end
            INIT: begin
                data_reg <= 8'h2A; // '*'
                state <= SEND_DATA;
            end
            SEND_DATA: begin
                hex_data_reg[27:0] <= {4'b0, msg[(largo-1)*4+3:(largo-1)*4]};
                if (hex_data_reg[28] == 1'b0) begin
                    dato <= data_reg;
                    dato_val <= 1'b1;
                    state <= END_LINE;
                end else begin
                    state <= SEND_DATA;
                end
            end
            END_LINE: begin
                if (dato_listo) begin
                    dato <= 8'h7C; // ';'
                    dato_val <= 1'b1;
                    state <= IDLE;
                end
            end
            default: state <= IDLE;
        endcase
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) listo <= 1'b0;
    else if (state == SEND_DATA && dato_val == 1'b1) listo <= 1'b1;
    else listo <= 1'b0;
end

endmodule
