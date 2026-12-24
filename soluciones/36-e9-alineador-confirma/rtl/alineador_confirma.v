// Alineador de comas con confirmación: bloqueado, solo cambia de desfase
// tras dos comas seguidas en el mismo desfase nuevo (ejercicio 9, cap. 36).
module alineador_confirma (
    input  wire       clk,
    input  wire       rst,
    input  wire       ent_val,
    input  wire [9:0] ent,
    output reg  [9:0] sal,
    output reg        coma,
    output reg        bloqueado,
    output reg  [3:0] desfase
);
    reg  [9:0]  prev;
    wire [19:0] w = {prev, ent};
    reg  [9:0]  hay;
    reg  [3:0]  o_min, pend, nuevo;
    reg         pend_val;
    integer o;
    always @* begin
        for (o = 0; o < 10; o = o + 1)
            hay[o] = (w[19-o -: 7] == 7'b0011111) || (w[19-o -: 7] == 7'b1100000);
        o_min = 4'd0;
        for (o = 9; o >= 0; o = o - 1)
            if (hay[o])
                o_min = o;
        // se acepta sin bloqueo, en el desfase actual o con la candidata confirmada
        if (|hay && (!bloqueado || o_min == desfase || (pend_val && o_min == pend)))
            nuevo = o_min;
        else
            nuevo = desfase;
    end

    always @(posedge clk)
        if (rst) begin
            prev <= 10'd0;
            desfase <= 4'd0;
            bloqueado <= 1'b0;
            coma <= 1'b0;
            sal <= 10'd0;
            pend <= 4'd0;
            pend_val <= 1'b0;
        end else if (ent_val) begin
            prev <= ent;
            desfase <= nuevo;
            coma <= |hay;
            if (|hay) begin
                bloqueado <= 1'b1;
                if (nuevo == o_min)
                    pend_val <= 1'b0;            // aceptada: no queda candidata
                else begin
                    pend <= o_min;               // primera coma en otro desfase
                    pend_val <= 1'b1;
                end
            end
            sal <= w[19-nuevo -: 10];
        end
endmodule
