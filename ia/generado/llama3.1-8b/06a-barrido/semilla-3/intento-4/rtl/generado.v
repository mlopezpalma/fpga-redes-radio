module barrido #(parameter N_LED = 6, DIV = 4, M = 3) (
    input clk,
    input rst,
    input boton,
    output reg led,
    output reg pausa
);

reg s1, s2;
reg cr;
reg [M+1:0] cuenta;
reg dir, alto, previo, estable;
reg tick; // Declarar tick como registro

always @(posedge clk)
begin
    // sincronizador y antirrebote
    if (rst)
        begin
            s1 <= 0;
            s2 <= 0;
            cr <= 0;
            cuenta <= 0;
            tick <= 0; // Asignar valor inicial a tick
            pausa <= 0;
            led <= 1;
        end
    else
        begin
            s1 <= boton;
            s2 <= s1;
            if (~s2 & ~estable)
                cr <= 0;
            else if (cr == (1 << M) - 1)
                begin
                    estable <= s2;
                    cr <= 0;
                end
            else
                cr <= cr + 1;
            previo <= estable;
            if (estable & ~previo)
                pausa <= 1 - pausa;
        end
    // divisor
    if (cuenta == DIV - 1)
        begin
            cuenta <= 0;
            tick <= 1; // Asignar valor de 1 a tick
        end
    else
        begin
            cuenta <= cuenta + 1;
            tick <= 0;
        end
    // barrido
    if (tick & ~pausa)
        begin
            alto <= (led >> (N_LED - 1)) & 1;
            if (!dir & alto)
                begin
                    dir <= 1;
                    led <= led >> 1;
                end
            else if (dir & led & 1)
                begin
                    dir <= 0;
                    led <= led << 1;
                end
            else if (!dir)
                begin
                    led <= (led << 1) & ((1 << N_LED) - 1);
                end
            else
                begin
                    led <= led >> 1;
                end
        end
end

assign pausa = ~tick; // Asignar valor a pausa usando un assign

endmodule
