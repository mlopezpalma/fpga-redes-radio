// Modulador QPSK con filtro de raíz de coseno alzado (46a).
// Mapeo Gray (bit 1 → I, bit 0 → Q; 0 → +1, 1 → −1), relleno con L−1 ceros
// y el FIR de 26a (hdl/26a-fir/rtl/fir_ts.v) en cada rama: interpolación por L.
module mod_qpsk #(
    parameter L = 4                      // muestras por símbolo
) (
    input  wire               clk,
    input  wire               rst,
    input  wire [1:0]         d,         // símbolo: se lee cuando pide = 1
    output wire               pide,
    output wire signed [15:0] i,
    output wire signed [15:0] q,
    output wire               iq_val
);
    reg run;                             // 1 desde el primer ciclo sin reset
    reg [$clog2(L)-1:0] ph;              // posición dentro del símbolo
    reg signed [1:0] xi, xq;             // −1, 0 o +1
    reg xv;

    assign pide = run & (ph == 0);

    always @(posedge clk) begin
        if (rst) begin
            run <= 1'b0;
            ph  <= 0;
            xv  <= 1'b0;
        end else begin
            run <= 1'b1;
            xv  <= run;
            if (run) ph <= (ph == L - 1) ? 0 : ph + 1'b1;
        end
        // mapeo Gray en el ciclo del símbolo; ceros en los L−1 siguientes
        xi <= pide ? (d[1] ? -2'sd1 : 2'sd1) : 2'sd0;
        xq <= pide ? (d[0] ? -2'sd1 : 2'sd1) : 2'sd0;
    end

    // RRC de 25 tomas, beta = 0,35, coeficientes de modelo.py (rrc_tx.hex)
    fir_ts #(.N(25), .WX(2), .WC(18), .FRAC(4), .WA(21), .WO(16),
             .SIMETRICO(1), .COEF("rrc_tx.hex"))
        u_i (.clk(clk), .rst(rst), .x(xi), .x_val(xv), .y(i), .y_val(iq_val));
    fir_ts #(.N(25), .WX(2), .WC(18), .FRAC(4), .WA(21), .WO(16),
             .SIMETRICO(1), .COEF("rrc_tx.hex"))
        u_q (.clk(clk), .rst(rst), .x(xq), .x_val(xv), .y(q), .y_val());
endmodule
