module ddc1 #(parameter WM=18, R=16, NC=4, NF=21, WA=36, COEF="ddc_comp.hex") (
    input wire clk,
    input wire rst,
    input wire [31:0] fcw,
    input wire b,
    output reg signed [WM-1:0] y_i,
    output reg signed [WM-1:0] y_q,
    output reg y_val
);
import nco from "nco.sv";
import cic from "cic.sv";
import fir_ts from "fir_ts.sv";

reg [31:0] s_[NC-1:0];
reg [31:0] c_[NC-1:0];

always @(posedge clk or posedge rst) begin
    if (rst) begin
        y_i <= 0;
        y_q <= 0;
        y_val <= 0;
    end else begin
        {s_, c_} = nco(fcw, b);
        reg signed [WM-1:0] mi, mq;
        mi = (4 * s_) * b - (4 * c_) * !b;
        mq = -(4 * s_) * b + (4 * c_) * !b;
        wire signed [WA-1:0] ci, cq;
        {ci, _} = cic(mi, R, NC, 1, WM);
        {cq, _} = cic(mq, R, NC, 1, WM);
        y_i <= ci[WM-2:0];
        y_q <= cq[WM-2:0];
        y_val <= 1;
    end
end

endmodule
