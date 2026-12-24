// DDC (44a): NCO de 43a, mezclador IQ, CIC de 29a y compensador FIR de 26a con ↓2.
// y = ((x · e^(-j·fase)) * h_CIC ↓R) * h_comp ↓2; una muestra de x por ciclo.
module ddc #(
    parameter WX   = 12,              // bits del ADC
    parameter WM   = 18,              // bits de I y Q tras el mezclador
    parameter R    = 16,              // diezmado del CIC
    parameter NC   = 4,               // etapas del CIC
    parameter NF   = 21,              // tomas del compensador
    parameter WA   = 36,              // bits de las sumas del FIR
    parameter COEF = "ddc_comp.hex"   // coeficientes Q1.17 del compensador
) (
    input  wire                 clk,
    input  wire                 rst,
    input  wire [31:0]          fcw,    // palabra de sintonía (con signo)
    input  wire signed [WX-1:0] x,      // muestra del ADC
    output reg  signed [WM-1:0] y_i,
    output reg  signed [WM-1:0] y_q,
    output reg                  y_val
);
    localparam S = WX + 15 - WM;        // bits que tira el redondeo del producto

    // oscilador local: el NCO de 43a (latencia de 3 flancos desde la fase)
    wire signed [15:0] seno, coseno;
    nco #(.N(32), .P(12), .A(16)) u_nco (.clk(clk), .rst(rst), .fcw(fcw),
                                         .seno(seno), .coseno(coseno));

    // x espera 3 flancos para llegar junto con su fase
    reg signed [WX-1:0] x0, x1, x2, x3;
    reg [5:0] v;                        // validez de cada etapa
    always @(posedge clk) begin
        {x3, x2, x1, x0} <= {x2, x1, x0, x};
        v <= rst ? 6'b0 : {v[4:0], 1'b1};
    end

    // mezclador: I = x·cos, Q = -x·sen (dos productos: dos DSP)
    reg  signed [WX+15:0] pi, pq;
    reg  signed [WM-1:0]  mi, mq;
    wire signed [WX+16:0] rnd = 1 <<< (S - 1);
    always @(posedge clk) begin
        pi <= x3 * coseno;
        pq <= x3 * seno;
        mi <= ($signed({pi[WX+15], pi}) + rnd) >>> S;
        mq <= (-$signed({pq[WX+15], pq}) + rnd) >>> S;
    end
    wire vm = v[5];

    // CIC de 29a en cada rama: ↓R sin multiplicadores
    wire signed [WM-1:0] ci, cq;
    wire                 c_val, c_val_q;
    cic_dec #(.R(R), .N(NC), .M(1), .WIN(WM), .WOUT(WM)) u_cic_i
        (.clk(clk), .rst(rst), .x(mi), .x_val(vm), .y(ci), .y_val(c_val));
    cic_dec #(.R(R), .N(NC), .M(1), .WIN(WM), .WOUT(WM)) u_cic_q
        (.clk(clk), .rst(rst), .x(mq), .x_val(vm), .y(cq), .y_val(c_val_q));

    // compensador FIR de 26a a la tasa fs/R
    wire signed [WM-1:0] fi, fq;
    wire                 f_val, f_val_q;
    fir_ts #(.N(NF), .WX(WM), .WC(18), .FRAC(17), .WA(WA), .WO(WM),
             .SIMETRICO(1), .COEF(COEF)) u_fir_i
        (.clk(clk), .rst(rst), .x(ci), .x_val(c_val), .y(fi), .y_val(f_val));
    fir_ts #(.N(NF), .WX(WM), .WC(18), .FRAC(17), .WA(WA), .WO(WM),
             .SIMETRICO(1), .COEF(COEF)) u_fir_q
        (.clk(clk), .rst(rst), .x(cq), .x_val(c_val), .y(fq), .y_val(f_val_q));

    // ↓2: sale una de cada dos salidas del FIR (la segunda)
    reg par;
    always @(posedge clk) begin
        if (rst)        par <= 1'b0;
        else if (f_val) par <= ~par;
        y_val <= !rst && f_val && par;
        if (f_val && par) begin
            y_i <= fi;
            y_q <= fq;
        end
    end
endmodule
