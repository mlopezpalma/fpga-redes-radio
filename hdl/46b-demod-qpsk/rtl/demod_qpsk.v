// Demodulador QPSK con filtro adaptado y decisión por el signo (46b).
// El filtro adaptado es el FIR de 26a (hdl/26a-fir/rtl/fir_ts.v) con el RRC del
// modulador. Sincronía perfecta: decide en la muestra FASE de cada L (cap. 47).
module demod_qpsk #(
    parameter L    = 4,                  // muestras por símbolo
    parameter FASE = 0                   // instante de decisión, 0…L−1
) (
    input  wire               clk,
    input  wire               rst,
    input  wire signed [15:0] i,
    input  wire signed [15:0] q,
    input  wire               iq_val,
    output reg  signed [15:0] zi,        // muestras de decisión (decisión blanda)
    output reg  signed [15:0] zq,
    output reg  [1:0]         d,         // símbolo decidido
    output reg                d_val
);
    wire signed [15:0] yi, yq;
    wire yv;

    // RRC adaptado de 25 tomas en Q1.17 (rrc_rx.hex, de modelo.py)
    fir_ts #(.N(25), .WX(16), .WC(18), .FRAC(17), .WA(35), .WO(16),
             .SIMETRICO(1), .COEF("rrc_rx.hex"))
        u_i (.clk(clk), .rst(rst), .x(i), .x_val(iq_val), .y(yi), .y_val(yv));
    fir_ts #(.N(25), .WX(16), .WC(18), .FRAC(17), .WA(35), .WO(16),
             .SIMETRICO(1), .COEF("rrc_rx.hex"))
        u_q (.clk(clk), .rst(rst), .x(q), .x_val(iq_val), .y(yq), .y_val());

    reg [$clog2(L)-1:0] cnt;             // muestra dentro del símbolo
    wire toma = yv && (cnt == FASE);

    always @(posedge clk) begin
        if (rst)     cnt <= 0;
        else if (yv) cnt <= (cnt == L - 1) ? 0 : cnt + 1'b1;
        d_val <= ~rst & toma;
        if (toma) begin
            zi <= yi;
            zq <= yq;
            d  <= {yi[15], yq[15]};      // signo = bit: inverso del Gray
        end
    end
endmodule
