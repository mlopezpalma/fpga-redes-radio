module ddc1 #(
    parameter WM = 18,
    parameter R = 16,
    parameter NC = 4,
    parameter NF = 21,
    parameter WA = 36,
    parameter COEF="ddc_comp.hex"
) (
    input wire clk,
    input wire rst,
    input wire [31:0] fcw,
    input wire b,
    output reg signed [WM-1:0] y_i,
    output reg signed [WM-1:0] y_q,
    output reg y_val
);

import nco from "nco.sv" (
    .clk(clk),
    .rst(rst),
    .fcw(fcw),
    .s(s),
    .c(c)
);
import cic from "cic.sv" (
    .clk(clk),
    .rst(rst),
    .data_in(data_i),
    .data_out(data_o),
    .coefficient(coef),
    .filter_order(NC),
    .sample_rate(R),
    .word_length(WA)
);
import fir from "fir_ts.sv" (
    .clk(clk),
    .rst(rst),
    .data_in(data_i),
    .data_out(data_o),
    .coefficient(COEF),
    .filter_order(NF),
    .output_word_length(WM)
);

reg signed [WM-1:0] mi;
reg signed [WM-1:0] mq;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        y_i <= 0;
        y_q <= 0;
        y_val <= 0;
    end else begin
        s <= c;
        c <= ~c;
        mi <= {4 * c, b} - {4 * s, b};
        mq <= {-4 * s, b} + {4 * c, b};
        
        cic #(.WM(WM), .WA(WA)) ci (
            .clk(clk),
            .rst(rst),
            .data_in(mi),
            .coefficient(coef),
            .filter_order(NC),
            .sample_rate(R),
            .data_out(y_i)
        );
        
        cic #(.WM(WM), .WA(WA)) cq (
            .clk(clk),
            .rst(rst),
            .data_in(mq),
            .coefficient(coef),
            .filter_order(NC),
            .sample_rate(R),
            .data_out(y_q)
        );
        
        fir #(.WM(WM)) fi (
            .clk(clk),
            .rst(rst),
            .data_in(y_i),
            .coefficient(COEF),
            .filter_order(NF),
            .data_out(y_val)
        );
    end
end

endmodule
