// Ejercicio 39.9: DDC para el bit del sigma-delta de 44b. La entrada vale +1 o -1,
// así que el mezclador no multiplica: elige cos o -cos (y -sen o sen), ×4 a 18 bits.
module ddc1 #(
    parameter WM   = 18,
    parameter R    = 16,
    parameter NC   = 4,
    parameter NF   = 21,
    parameter WA   = 36,
    parameter COEF = "ddc_comp.hex"
) (
    input  wire                 clk,
    input  wire                 rst,
    input  wire [31:0]          fcw,
    input  wire                 b,       // bit del modulador: 1 -> +1, 0 -> -1
    output reg  signed [WM-1:0] y_i,
    output reg  signed [WM-1:0] y_q,
    output reg                  y_val
);
    wire signed [15:0] seno, coseno;
    nco #(.N(32), .P(12), .A(16)) u_nco (.clk(clk), .rst(rst), .fcw(fcw),
                                         .seno(seno), .coseno(coseno));
    reg  [3:0] bd;                       // el bit espera a su fase (3 flancos)
    reg  [4:0] v;
    reg  signed [WM-1:0] mi, mq;
    wire signed [WM-1:0] c4 = {{(WM-18){coseno[15]}}, coseno, 2'b00};
    wire signed [WM-1:0] s4 = {{(WM-18){seno[15]}}, seno, 2'b00};
    always @(posedge clk) begin
        bd <= {bd[2:0], b};
        v  <= rst ? 5'b0 : {v[3:0], 1'b1};
        mi <= bd[3] ? c4 : -c4;          // negación condicional: sin DSP
        mq <= bd[3] ? -s4 : s4;
    end

    wire signed [WM-1:0] ci, cq, fi, fq;
    wire c_val, c_val_q, f_val, f_val_q;
    cic_dec #(.R(R), .N(NC), .M(1), .WIN(WM), .WOUT(WM)) u_cic_i
        (.clk(clk), .rst(rst), .x(mi), .x_val(v[4]), .y(ci), .y_val(c_val));
    cic_dec #(.R(R), .N(NC), .M(1), .WIN(WM), .WOUT(WM)) u_cic_q
        (.clk(clk), .rst(rst), .x(mq), .x_val(v[4]), .y(cq), .y_val(c_val_q));
    fir_ts #(.N(NF), .WX(WM), .WC(18), .FRAC(17), .WA(WA), .WO(WM),
             .SIMETRICO(1), .COEF(COEF)) u_fir_i
        (.clk(clk), .rst(rst), .x(ci), .x_val(c_val), .y(fi), .y_val(f_val));
    fir_ts #(.N(NF), .WX(WM), .WC(18), .FRAC(17), .WA(WA), .WO(WM),
             .SIMETRICO(1), .COEF(COEF)) u_fir_q
        (.clk(clk), .rst(rst), .x(cq), .x_val(c_val), .y(fq), .y_val(f_val_q));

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
