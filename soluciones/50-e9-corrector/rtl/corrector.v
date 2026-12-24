// Corrector de un bit para el receptor 50a: compara el síndrome con los de
// los 112 errores de un bit y cambia el bit que coincide. Entradas
// registradas; latencia 2.
module corrector (
    input  wire         clk,
    input  wire         rst,
    input  wire [111:0] msg,        // como sale de adsb_rx
    input  wire         largo,
    input  wire [23:0]  sindrome,
    input  wire         val,
    output reg  [111:0] msg_c,
    output reg          ok,         // síndrome cero o corregido
    output reg          corregido,
    output reg          val_c
);
    // síndrome de un error en el bit k (0 = primero): x^(111-k) mod G(x)
    function [23:0] sind_bit(input integer k);
        integer j;
        reg [24:0] r;
        begin
            r = 25'd1;
            for (j = 0; j < 111 - k; j = j + 1) begin
                r = r << 1;
                if (r[24]) r = r ^ 25'h1FFF409;
            end
            sind_bit = r[23:0];
        end
    endfunction

    // registro de entrada
    reg [111:0] m_r;
    reg         l_r, v_r;
    reg [23:0]  s_r;
    always @(posedge clk)
        if (rst)
            v_r <= 1'b0;
        else begin
            v_r <= val;
            m_r <= msg;
            l_r <= largo;
            s_r <= sindrome;
        end

    wire [111:0] mascara;
    genvar p;
    generate
        for (p = 0; p < 112; p = p + 1) begin : g_bit
            localparam [23:0] SL = sind_bit(p);
            localparam [23:0] SC = (p < 56) ? sind_bit(p + 56) : 24'd0;
            if (p < 56) begin : g_corto
                assign mascara[111 - p] = l_r ? (s_r == SL) : (s_r == SC);
            end else begin : g_largo
                assign mascara[111 - p] = l_r && (s_r == SL);
            end
        end
    endgenerate

    always @(posedge clk)
        if (rst)
            val_c <= 1'b0;
        else begin
            val_c <= v_r;
            msg_c <= m_r ^ mascara;
            corregido <= |mascara;
            ok <= (s_r == 24'd0) || (|mascara);
        end
endmodule
