module ddc #(parameter WX=12, parameter WM=18, parameter R=16, parameter NC=4, parameter NF=21, parameter WA=36, parameter COEF="ddc_comp.hex") (
    input clk,
    input rst,
    input [WX-1:0] x,
    output reg y_val,
    output reg signed [WM-1:0] y_i,
    output reg signed [WM-1:0] y_q
);

// Import NCO module
module nco #(parameter N=32, parameter P=12, parameter A=16) (
    input clk,
    input rst,
    input [N-1:0] fcw,
    output reg [A-1:0] s,
    output reg [A-1:0] c
);
    // Implementation of NCO module (38a)
endmodule

// Import CIC_decimator module
module cic_dec #(parameter R=16, parameter WIN=18, parameter WOUT=18) (
    input clk,
    input rst,
    input signed [WIN-1:0] mi,
    input c_val,
    output reg signed [WOUT-1:0] ci
);
    // Implementation of CIC_decimator module (24a)
endmodule

// Import FIR module
module fir_ts #(parameter NF=21, parameter WA=36) (
    input clk,
    input rst,
    input signed [WA-1:0] ci,
    output reg signed [WM-1:0] fi
);
    // Implementation of FIR module (21a)
endmodule

// DDC Module
reg signed [WX+14-WM:0] x_red;
wire signed [WM-1:0] y_i_int, y_q_int;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        y_val <= 0;
        y_i <= 0;
        y_q <= 0;
    end else begin
        x_red <= {x[WX-1:0], {15{1'b0}}}; // Redondeo a +2^(S-1)
        y_val <= 1; // Retrasar 3 ciclos para alinear con fase
        
        if (y_val) begin
            nco #(.N(32), .P(12), .A(16)) nco_inst (
                .clk(clk),
                .rst(rst),
                .fcw({x[WX-1:0], {12{1'b0}}}),
                .s(s),
                .c(c)
            );
            
            cic_dec #(.R(R), .WIN(WX+15-WM), .WOUT(WM)) cic_inst (
                .clk(clk),
                .rst(rst),
                .mi({x_red, {15{1'b0}}}),
                .c_val(1),
                .ci(ci)
            );
            
            fir_ts #(.NF(NF), .WA(WA)) fir_inst (
                .clk(clk),
                .rst(rst),
                .ci({ci[WM-1:0], {16{1'b0}}}),
                .fi(y_i_int)
            );
            
            y_q <= -y_i_int;
            if (y_val) begin
                y_i <= y_i_int;
                y_q <= -y_i_int;
                y_val <= 0;
            end else begin
                y_val <= 1;
            end
        end
    end
end

endmodule
