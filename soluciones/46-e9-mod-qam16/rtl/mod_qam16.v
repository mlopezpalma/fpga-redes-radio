// Modulador 16-QAM (solución del ejercicio 41.9): el de 46a con 4 bits por símbolo.
// Gray por eje: 00 → +3, 01 → +1, 11 → −1, 10 → −3 (d[3:2] → I, d[1:0] → Q).
module mod_qam16 #(
    parameter L = 4
) (
    input  wire               clk,
    input  wire               rst,
    input  wire [3:0]         d,
    output wire               pide,
    output wire signed [15:0] i,
    output wire signed [15:0] q,
    output wire               iq_val
);
    reg run;
    reg [$clog2(L)-1:0] ph;
    reg signed [2:0] xi, xq;             // −3, −1, 0, +1 o +3
    reg xv;

    function signed [2:0] nivel(input [1:0] b);
        case (b)
            2'b00:   nivel = 3'sd3;
            2'b01:   nivel = 3'sd1;
            2'b11:   nivel = -3'sd1;
            default: nivel = -3'sd3;
        endcase
    endfunction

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
        xi <= pide ? nivel(d[3:2]) : 3'sd0;
        xq <= pide ? nivel(d[1:0]) : 3'sd0;
    end

    // el mismo RRC de 46a; WX = 3 y una suma un bit más ancha (cota L1)
    fir_ts #(.N(25), .WX(3), .WC(18), .FRAC(4), .WA(22), .WO(16),
             .SIMETRICO(1), .COEF("rrc_tx.hex"))
        u_i (.clk(clk), .rst(rst), .x(xi), .x_val(xv), .y(i), .y_val(iq_val));
    fir_ts #(.N(25), .WX(3), .WC(18), .FRAC(4), .WA(22), .WO(16),
             .SIMETRICO(1), .COEF("rrc_tx.hex"))
        u_q (.clk(clk), .rst(rst), .x(xq), .x_val(xv), .y(q), .y_val());
endmodule
