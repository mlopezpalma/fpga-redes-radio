module ddc(
    input  clk,
    input  rst,

    // Entrada del ADC
    input  [WX-1:0] x,

    output reg signed [WM-1:0] y_i, y_q,

    // Salidas del DDC
    output reg c_val,

    // NCO
    output reg signed [A-1:0] s_, c_
);

    parameter WX = 12;
    parameter WM = 18;
    parameter R = 16;
    parameter NC = 4;
    parameter NF = 21;

    localparam S = WX + 15 - WM;

    // Coeficientes FIR (inicializados con los valores por defecto)
    reg signed [NF-1:0] coef_fir;
    assign coef_fir = COEF ? {COEF, {WA{1'b0}} : {NF{1'b0}};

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
        .y(y_cic)
    );

    // Instancia del FIR
    fir_ts fir_inst(
        .clk(clk),
        .rst(rst),
        .x(y_cic),
        .coef(coef_fir),
        .y(y_if, y_qf)
    );

    // Mezclador
    reg signed [S-1:0] mi;
    reg signed [S-1:0] mq;

    always @(posedge clk)
        if (rst) begin
            c_val <= 0;
            mi <= 0;
            mq <= 0;
        end else begin
            // Mezclador
            assign {mi[WM-1:0]} = (int(x) * int(c_) + 1 << (S - 1)) >> S;
            assign {-mq[WM-1:0]} = (-int(x) * int(s_) + 1 << (S - 1)) >> S;

            // Redondeo y salida del DDC
            if (c_val) c_val <= c_val + 1;
        end

    assign y_i = mi[WM-1:0];
    assign y_q = mq[WM-1:0];

endmodule
