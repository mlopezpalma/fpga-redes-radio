module ddc #(
    parameter WX=12,
    parameter WM=18,
    parameter R=16,
    parameter NC=4,
    parameter NF=21,
    parameter WA=36,
    COEF="ddc_comp.hex"
) (
    input clk,
    input rst,
    input [WX-1:0] x,
    output reg y_val,
    output reg signed [WM-1:0] y_i,
    output reg signed [WM-1:0] y_q
);
    localparam S = WX + 15 - WM;
    
    wire signed [WA-1:0] mi, mq;
    wire [NC-1:0] ci, cq;
    wire signed [WM-1:0] fi, fq;
    
    nco #(.N(32), .P(12), .A(16)) nco_inst (
        .clk(clk),
        .rst(rst),
        .fcw({{16{1'b0}}, 12'h800}), // Example FCW value
        .c_val(),
        .mi(mi),
        .c_val()
    );
    
    cic_dec #(.R(R), .N(32)) cic_inst (
        .clk(clk),
        .rst(rst),
        .win(mi),
        .wout(ci)
    );
    
    fir_ts #(.NF(NF), .WM(WM), .WA(WA)) fir_inst (
        .clk(clk),
        .rst(rst),
        .ci(ci),
        .cq(cq),
        .fi(fi),
        .fq(fq)
    );
    
    always @(posedge clk) begin
        if (rst) begin
            y_val <= 1'b0;
            y_i <= 0;
            y_q <= 0;
        end else begin
            mi <= x * cos(2.0 * pi * nco_inst.fcw / (1 << 32));
            mq <= -x * sin(2.0 * pi * nco_inst.fcw / (1 << 32));
            
            ci <= cic_inst.ci;
            cq <= cic_inst.cq;
            
            fi <= fir_inst.fi;
            fq <= fir_inst.fq;
            
            y_val <= 1'b1;
            y_i <= fi[WM-1:0];
            y_q <= -fq[WM-1:0];
        end
    end
endmodule
