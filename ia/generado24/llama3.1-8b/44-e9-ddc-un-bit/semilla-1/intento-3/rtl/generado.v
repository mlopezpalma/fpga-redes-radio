module ddc1 #(parameter WM=18, R=16, NC=4, NF=21, WA=36, COEF="ddc_comp.hex") (
    input clk,
    input rst_n,
    input [31:0] fcw,
    input b,
    output signed [WM-1:0] y_i,
    output signed [WM-1:0] y_q,
    output reg y_val
);

reg signed [WA-1:0] s_out;
reg signed [WA-1:0] c_out;

// NCO reutilizado de 43a.
NCO #(WA) nco (
    .clk(clk),
    .rst_n(rst_n),
    .fcw(fcw),
    .s(s_out),
    .c(c_out)
);

// Ciclador reutilizado de 29a.
CIC cic_dec #(R, NC) cic_dec (
    .mi(mi),
    .mq(mq),
    .wm(WM),
    .y_i(y_i_out),
    .y_q(y_q_out)
);

// Filtro reutilizado de 26a.
FIR fir_ts #(NF, WA) fir_ts (
    .c(c_out),
    .s(s_out),
    .coef(COEF),
    .y(y_out)
);

reg signed [R-1:0] mi;
reg signed [R-1:0] mq;

reg signed [NC-1:0] y_i_out;
reg signed [NC-1:0] y_q_out;

reg signed [NF-1:0] y_out;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        s_out <= 0;
        c_out <= 0;
        mi <= 0;
        mq <= 0;
        y_i_out <= 0;
        y_q_out <= 0;
        y_out <= 0;
        y_val <= 0;
    end else begin
        // Calcula el valor de mi y mq.
        if (b == 1) begin
            mi = -4 * c_out;
            mq = 4 * s_out;
        end else begin
            mi = 4 * c_out;
            mq = -4 * s_out;
        end

        // Aplica el ciclador a mi y mq.
        cic_dec.mi <= mi;
        cic_dec.mq <= mq;

        // Espera un ciclo para que los valores se estabilicen en el ciclador.
        #1;

        // Obtiene los resultados del ciclador.
        y_i_out <= cic_dec.y_i;
        y_q_out <= cic_dec.y_q;

        // Aplica el filtro a c y s.
        fir_ts.c <= c_out;
        fir_ts.s <= s_out;

        // Espera un ciclo para que los valores se estabilicen en el filtro.
        #1;

        // Obtiene los resultados del filtro.
        y_out <= fir_ts.y;

        // Establece la salida y_val cuando la salida del filtro no es cero.
        if (y_out != 0) begin
            y_val <= 1;
        end else begin
            y_val <= 0;
        end
    end
end

// Entradas y salidas de los módulos reutilizados.
assign nco.s = s_out;
assign nco.c = c_out;

assign cic_dec.mi = mi;
assign cic_dec.mq = mq;

assign fir_ts.c = c_out;
assign fir_ts.s = s_out;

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
