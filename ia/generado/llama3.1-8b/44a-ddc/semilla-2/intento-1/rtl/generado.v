module ddc(
    input  clk,
    input  rst,
    input  [WX-1:0] x,
    output reg signed [WM-1:0] y_i, y_q,
    output reg c_val,

    // NCO
    output reg signed [A-1:0] s_, c_,

    // CIC
    output reg signed [NC-1:0] ci, cq,

    // FIR
    output reg signed [NF-1:0] fi, fq,
    output reg signed [WA-1:0] y_if, y_qf
);

    parameter WX = 12;
    parameter WM = 18;
    parameter R = 16;
    parameter NC = 4;
    parameter NF = 21;
    parameter WA = 36;

    // Máscaras para el ADC
    localparam MASK_ADC = (1 << WX) - 1;

    // Redondeo del mezclador
    localparam S = WX + 15 - WM;

    // Coeficientes FIR (inicializados con los valores por defecto)
    reg signed [NF-1:0] coef_fir;
    assign coef_fir = COEF ? {COEF, {WA{1'b0}} : {NF{1'b0}};

    // Instancia del NCO
    nco #(.N(N), .P(P), .A(A)) nco_inst(
        .clk(clk),
        .rst(rst),
        .fcw(fc_w),
        .s(s_), .c(c_)
    );

    // Instancia del CIC
    cic_dec cic_inst(
        .clk(clk),
        .rst(rst),
        .x(x & MASK_ADC),
        .y(ci, cq)
    );

    // Instancia del FIR
    fir_ts fir_inst(
        .clk(clk),
        .rst(rst),
        .x(ci, cq),
        .coef(coef_fir),
        .y(y_if, y_qf)
    );

    // Mezclador
    assign mi = (int(x) * int(c_) + 1 << (S - 1)) >> S;
    assign mq = (-int(x) * int(s_) + 1 << (S - 1)) >> S;

    // Redondeo y salida del DDC
    assign y_i = {mi[WM-1:0]};
    assign y_q = {-mq[WM-1:0]};

    // Contador de ciclos validos
    reg [R-1:0] c_val_cnt;
    always @(posedge clk)
        if (rst) c_val_cnt <= 0;
        else if (c_val) c_val_cnt <= c_val_cnt + 1;

    // Salida del contador de ciclos validos
    assign c_val = (c_val_cnt >= R);

endmodule
