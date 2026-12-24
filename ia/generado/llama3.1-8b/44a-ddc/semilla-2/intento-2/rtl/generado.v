module ddc(
    input  clk,
    input  rst,
    input  [WX-1:0] x,

    output reg signed [WM-1:0] y_i, y_q,
    output reg c_val,

    output reg signed [A-1:0] s_, c_,

    output reg signed [NC-1:0] ci, cq,

    output reg signed [NF-1:0] fi, fq
);

    parameter WX = 12;
    parameter WM = 18;
    parameter R = 16;
    parameter NC = 4;
    parameter NF = 21;

    localparam S = WX + 15 - WM;

    // Instancia del NCO
    nco #(.N(32), .P(12), .A(16)) nco_inst(
        .clk(clk),
        .rst(rst),
        .fcw(fc_w),
        .s(s_), .c(c_)
    );

    // Instancia del CIC
    cic_dec cic_inst(
        .clk(clk),
        .rst(rst),
        .x(x),
        .y(ci, cq)
    );

    // Instancia del FIR
    fir_ts fir_inst(
        .clk(clk),
        .rst(rst),
        .x(ci),
        .coef(COEF),
        .y(fi, fq)
    );

    // Mezclador
    reg signed [S-1:0] mi;
    reg signed [S-1:0] mq;
    assign {mi[WM-1:0]} = (int(x) * int(c_) + 1 << (S - 1)) >> S;
    assign {-mq[WM-1:0]} = (-int(x) * int(s_) + 1 << (S - 1)) >> S;

    // Redondeo y salida del DDC
    always @(posedge clk)
        if (rst) begin
            y_i <= 0;
            y_q <= 0;
            c_val <= 0;
        end else begin
            y_i <= mi[WM-1:0];
            y_q <= mq[WM-1:0];
            if (c_val) c_val <= c_val + 1;
        end

endmodule
