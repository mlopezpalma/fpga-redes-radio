module ddc1 #(parameter WM=18, R=16, NC=4, NF=21, WA=36, COEF="ddc_comp.hex") (
    input wire clk,
    input wire rst,
    input wire [31:0] fcw,
    input wire b,
    output reg signed [WM-1:0] y_i,
    output reg signed [WM-1:0] y_q,
    output reg y_val
);

import nco from "nco.v";
import cic from "cic.v";
import fir_ts from "fir_ts.v";

reg signed [35:0] s_, c_;
reg signed [WM-1:0] mi, mq;
wire signed [WM-1:0] ci, cq;

// NCO
nco #(.WM(WM), .R(R), .NC(NC)) nco_inst (
    .clk(clk),
    .rst(rst),
    .fcw(fcw[31:28]),
    .s(s_),
    .c(c_)
);

// Mixers
assign mi = (b ? 4 * c_ : -4 * c_);
assign mq = (b ? -4 * s_ : 4 * s_);

// CIC Decimation
cic #(.WM(WM), .R(R), .NC(NC)) cic_inst_i (
    .clk(clk),
    .rst(rst),
    .s_in(mi),
    .y_out(ci)
);

cic #(.WM(WM), .R(R), .NC(NC)) cic_inst_q (
    .clk(clk),
    .rst(rst),
    .s_in(mq),
    .y_out(cq)
);

// FIR Filter
wire signed [WM-1:0] fir_i, fir_q;
fir_ts #(.WA(WA), .NF(NF), .COEF(COEF)) fir_inst (
    .clk(clk),
    .rst(rst),
    .x_in(ci[WM-2:0]),
    .y_out(fir_i)
);

fir_ts #(.WA(WA), .NF(NF), .COEF(COEF)) fir_inst_q (
    .clk(clk),
    .rst(rst),
    .x_in(cq[WM-2:0]),
    .y_out(fir_q)
);

always @(posedge clk or posedge rst) begin
    if (rst) begin
        y_i <= 0;
        y_q <= 0;
        y_val <= 0;
    end else begin
        y_i <= fir_i[WM-1:2];
        y_q <= fir_q[WM-1:2];
        y_val <= 1;
    end
end

endmodule
