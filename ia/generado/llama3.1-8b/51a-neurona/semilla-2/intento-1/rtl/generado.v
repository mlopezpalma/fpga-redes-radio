module neurona(
    input  clk,
    input  rst,
    output val_sal,
    output [BX-1:0] y,

    // entradas sin signo
    input  [(WA-1):0] x,
    input  [(WA-1):0] w,

    // sesgo con signo
    input  [(BM-1):0] sesgo,

    // parámetros de la capa oculta
    input  [15:0] m0,      // M = m0·2^-desp
    input  [6:0] desp,     // desplazamiento (1 ≤ desp ≤ 63)
    parameter BX=8,         // anchura de salida (bits del recorte)
    parameter BW=8,         // anchura de w sin signo (bits del producto)
    parameter NLOG=8,       // anchura del acumulador (bits para evitar desbordar)
    parameter BM=16        // anchura de m0 sin signo (bits del producto por M)
);

reg [(WA-1):0] p;
reg [(BM-1):0] prod;
reg [(NLOG+1):0] acc, fin2;
reg [(BX-1):0] t, v3, v4;
reg val_sal;

always @(posedge clk) begin
    if (rst)
        {val_sal, y, p, prod, acc, fin2, v3, v4} <= 8'b00000000;
    else begin
        // etapa 1: producto x·w
        if (~val || primero)
            {p, prod, acc, fin2, v3, v4} <= {x*w, x*w, sesgo, 0, 0, 0};
        // etapa 2: acumulador
        else begin
            if (ultimo) begin
                {acc, fin2} <= {(sesgo + p), 1'b1};
            end
            else begin
                {acc, fin2} <= {(b + p), val_sal};
            end;
        end;
        // etapa 3: producto por m0
        if (fin2)
            v3 <= (acc * m0) >> (desp - 1);
        else
            prod <= acc * m0;
        // etapa 4: desplazamiento de desp-1 bits
        t <= prod >> (desp - 1);
        // etapa 5: redondeo y recorte
        v4 <= val_sal;
        if (~v4)
            y <= {t, t};
        else begin
            y <= min(max((t + 1) >> 1, 0), (1 << BX) - 1);
        end;
    end
end

always_comb begin
    // validación de salida
    val_sal = ~val & primero | ultimo;
end

endmodule
