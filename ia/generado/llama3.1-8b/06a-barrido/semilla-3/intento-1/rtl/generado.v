module barrido #(parameter N_LED = 6, DIV = 4, M = 3) (
    input rst,
    input boton,
    output reg led,
    output reg pausa
);

reg s1, s2;
reg cr;
reg [M+1:0] cuenta;
reg tick;

always @(posedge clk)
begin
    // sincronizador y antirrebote
    if (rst)
        begin
            s1 <= 0;
            s2 <= 0;
            cr <= 0;
            cuenta <= 0;
            tick <= 0;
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
            tick <= 1;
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

reg dir, alto, previo, estable;

assign pausa = ~tick;
endmodule

// barrido_tb.v
module barrido_tb();
    // Instancia del módulo barrido
    barrido #(6, 4, 3) u_barrido (
        .clk(clk),
        .rst(rst),
        .boton(boton),
        .led(led),
        .pausa(pausa)
    );
endmodule

// barrido.cst
set_global_assignment -name GENERIC_VALUE "6"
set_global_assignment -name GENERIC_VALUE "4"
set_global_assignment -name GENERIC_VALUE "3"

set_instance_assignment -name LOC "TAN20K:LED15" -to rst
set_instance_assignment -name LOC "TAN20K:I/O1" -to boton
set_instance_assignment -name LOC "TAN20K:O0" -to led
set_instance_assignment -name LOC "TAN20K:O1" -to pausa

set_clock_limit -name clk 27.000
