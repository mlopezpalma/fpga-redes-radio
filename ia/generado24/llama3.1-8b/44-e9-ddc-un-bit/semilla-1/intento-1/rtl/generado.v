// DDC del ejercicio 39.9: el de 44a con una entrada de un bit.
module ddc1 #(parameter WM=18, R=16, NC=4, NF=21, WA=36, COEF="ddc_comp.hex") (
    input clk,
    input rst_n,
    input [31:0] fcw,
    input b,
    output signed [WM-1:0] y_i,
    output signed [WM-1:0] y_q,
    output reg y_val
);

// NCO reutilizado de 43a.
NCO #(WA) nco (
    .clk(clk),
    .rst_n(rst_n),
    .fcw(fcw),
    .s(s),
    .c(c)
);

// Ciclador reutilizado de 29a.
CIC cic_dec #(R, NC) cic_dec (
    .mi(mi),
    .mq(mq),
    .wm(wm),
    .y_i(y_i),
    .y_q(y_q)
);

// Filtro reutilizado de 26a.
FIR fir_ts #(NF, WA) fir_ts (
    .c(c),
    .s(s),
    .coef(COEF),
    .y(y)
);

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        y_i <= 0;
        y_q <= 0;
        y_val <= 0;
    end else begin
        // Calcula el valor de mi y mq.
        mi = (4 * int'(c)) if (b == 1) else -(4 * int'(c));
        mq = -(4 * int'(s)) if (b == 0) else (4 * int'(s));

        // Aplica el ciclador a mi y mq.
        cic_dec.mi <= mi;
        cic_dec.mq <= mq;

        // Espera un ciclo para que los valores se estabilicen en el ciclador.
        #1;

        // Obtiene los resultados del ciclador.
        y_i <= cic_dec.y_i;
        y_q <= cic_dec.y_q;

        // Aplica el filtro a c y s.
        fir_ts.c <= c;
        fir_ts.s <= s;

        // Espera un ciclo para que los valores se estabilicen en el filtro.
        #1;

        // Obtiene los resultados del filtro.
        y <= fir_ts.y;

        // Establece la salida y_val cuando la salida del filtro no es cero.
        if (y != 0) begin
            y_val <= 1;
        end else begin
            y_val <= 0;
        end
    end
end

// Entradas y salidas de los módulos reutilizados.
assign nco.s = s;
assign nco.c = c;

assign cic_dec.mi = mi;
assign cic_dec.mq = mq;

assign fir_ts.c = c;
assign fir_ts.s = s;

endmodule

// Módulo NCO reutilizado de 43a.
module NCO #(parameter WA=36) (
    input clk,
    input rst_n,
    input [31:0] fcw,
    output reg signed [WA-1:0] s,
    output reg signed [WA-1:0] c
);

// Inicializa los valores de s y c.
initial begin
    s = 0;
    c = 0;
end

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        s <= 0;
        c <= 0;
    end else begin
        // Aplica el valor de fcw a los valores de s y c.
        s <= fcw[WA-1] ? -fcw : fcw;
        c <= fcw[WA-1] ? fcw : -fcw;
    end
end

endmodule

// Módulo Ciclador reutilizado de 29a.
module CIC #(parameter R=16, NC=4) (
    input signed [R-1:0] mi,
    input signed [R-1:0] mq,
    output reg signed [NC-1:0] y_i,
    output reg signed [NC-1:0] y_q
);

// Inicializa los valores de y_i y y_q.
initial begin
    y_i = 0;
    y_q = 0;
end

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        y_i <= 0;
        y_q <= 0;
    end else begin
        // Aplica el valor de mi a y_i.
        y_i <= mi[NC-1] ? -mi : mi;

        // Aplica el valor de mq a y_q.
        y_q <= mq[NC-1] ? -mq : mq;
    end
end

endmodule

// Módulo Filtro reutilizado de 26a.
module FIR #(parameter NF=21, WA) (
    input signed [WA-1:0] c,
    input signed [WA-1:0] s,
    output reg signed [NF-1:0] y
);

// Inicializa el valor de y.
initial begin
    y = 0;
end

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        y <= 0;
    end else begin
        // Aplica el valor de c a y.
        y <= (c[WA-1] ? -c : c);
    end
end

endmodule
