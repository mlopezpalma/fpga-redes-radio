module barrido_sentido(
    input clk,
    input rst_n,  // activo bajo
    input boton,
    output reg led [N_LED - 1:0],
    output reg dir
);

parameter N_LED = 6;
parameter DIV = 4;
parameter M = 3;

reg s1, s2;  // sincronizador de dos biestables
reg cr;      // cuenta del antirrebote (M bits)
reg pulso;   // pulsación detectada en el antirrebote

always @(posedge clk) begin
    if (~rst_n) begin
        s1 <= 0;
        s2 <= 0;
        cr <= 0;
        pulso <= 0;
    end else begin
        s1 <= boton;
        s2 <= s1;
        if (s2 == s_estable)
            cr <= 0;
        else if (cr == (1 << M) - 1)
            s_estable <= s2,
            cr <= 0;
        else
            cr <= cr + 1;
        pulso <= ~s_estable & s_previo;
    end
end

reg [M:0] s_estable, s_previo;  // sincronizador

always @(posedge clk) begin
    if (~rst_n) begin
        s_estable <= 0;
        s_previo <= 0;
    end else begin
        s_estable <= s2;
        s_previo <= s_estable;
    end
end

reg cuenta;  // divisor y paso del barrido
wire rst = ~rst_n;

always @(posedge clk) begin
    if (rst)
        cuenta <= 0;
    else if (cuenta == DIV - 1)
        cuenta <= 0;
    else
        cuenta <= cuenta + 1;
end

reg tick;  // paso del barrido

always @(posedge clk) begin
    if (~rst_n)
        tick <= 0;
    else if (cuenta == DIV - 1)
        tick <= 1;
    end

always @(posedge clk) begin
    if (~rst_n)
        led <= 1 << N_LED - 1;
    else if (tick || pulso)
        led <= (pulso ? ~led : led >> 1);
end

always @(posedge clk) begin
    if (~rst_n)
        dir <= 0;
    else if (tick)
        dir <= s_estable & ~dir;
end

endmodule
