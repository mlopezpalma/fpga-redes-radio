module neurona(
    input  clk,
    input  rst,

    output logic val_sal,
    output logic [(BX-1):0] y,

    // entradas sin signo
    input  [(WA-1):0] x,
    input  [(WA-1):0] w,

    // sesgo con signo
    input  [(BM-1):0] sesgo,

    // parámetros de la capa oculta
    parameter BX=8,         // anchura de salida (bits del recorte)
    parameter BW=8,         // anchura de w sin signo (bits del producto)
    parameter NLOG=8,       // anchura del acumulador (bits para evitar desbordar)
    parameter BM=16        // anchura de m0 sin signo (bits del producto por M),

    input  [15:0] m0,
    input  [6:0] desp
);

reg [(WA-1):0] p;
reg [(BM-1):0] prod;
reg [(NLOG+1):0] acc, fin2;
reg [(BX-1):0] t, v3, v4;

logic val_sal;
logic primero;
logic ultimo;

always @(posedge clk) begin
    if (rst)
        {val_sal, y, primero, ultimo, p, prod, acc, fin2, v3, v4} <= 10'b0000000000;
    else begin
        // etapa 1: producto x·w
        if (~val_sal || primero)
            {p, prod, acc, fin2, v3, v4} <= {x*w, x*w, m0, 0, 0, 0};
        // etapa 2: acumulador
        else begin
            if (ultimo) begin
                {acc, fin2} <= {(m0 + p), 1'b1};
            end
            else begin
                {acc, fin2} <= {(m0 + p), val_sal};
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
        if (~val_sal)
            y <= {t, t};
        else begin
            v4 <= val_sal;
            if (~v4)
                y <= {t, t};
            else begin
                y <= min(max((t + 1) >> 1, 0), (1 << BX) - 1);
            end;
        end;
    end
end

logic primero_val;

always_comb begin
    // validación de salida
    primero = ~val_sal & val_sal;
    ultimo = val_sal;
    val_sal = val_sal | primero_val;
    primero_val = ~val_sal & val_sal;
end

endmodule
