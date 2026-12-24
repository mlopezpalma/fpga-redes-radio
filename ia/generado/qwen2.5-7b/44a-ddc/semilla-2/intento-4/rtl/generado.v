module ddc #(parameter WX=12, WM=18, R=16, NC=4, NF=21, WA=36, COEF="ddc_comp.hex") (
    input clk,
    input rst,
    input [WX-1:0] x,
    output reg y_val,
    output reg signed [WM-1:0] y_i,
    output reg signed [WM-1:0] y_q
);

    // NCO instantiation
    wire signed [31:0] fcw;
    nco #(.N(32), .P(12), .A(16)) nco_inst (
        .clk(clk),
        .rst(rst),
        .fcw(fcw)
    );

    // CIC instantiation
    wire signed [WM-1:0] ci, cq;
    cic_dec #(.R(R), .NC(NC), .WM(WM)) cic_inst (
        .clk(clk),
        .rst(rst),
        .mi({x[WX+14:WX], x[WX-1:0]}),
        .ci(ci)
    );

    // FIR instantiation
    wire signed [WM-1:0] fi, fq;
    fir_ts #(.NF(NF), .WA(WA)) fir_inst (
        .clk(clk),
        .rst(rst),
        .fi({ci[WM+14:WM]} >> 2),  // Redondeo hacia +inf
        .fq({cq[WM+14:WM]} >> 2)   // Redondeo hacia +inf
    );

    // Mezclador
    reg signed [WX+14:0] x_m;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_m <= 0;
        end else begin
            x_m <= {x[WX+14:WX], x[WX-1:0]};
        end
    end

    // CIC phase delay
    reg [2:0] cic_phase;
    always @(posedge clk) begin
        if (~rst && (cic_phase == 3'b111)) begin
            cic_phase <= 3'b000;
        end else if (cic_phase < 3'b111) begin
            cic_phase <= cic_phase + 1;
        end
    end

    // I and Q calculation
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            y_val <= 0;
            y_i <= 0;
            y_q <= 0;
        end else if (cic_phase == 3'b111) begin
            y_val <= 1;
            y_i <= fi >> 1;
            y_q <= -fq >> 1;
        end
    end

endmodule
