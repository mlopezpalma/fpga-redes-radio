module barrido #(parameter N_LED = 6, DIV = 4, M = 3) (
    input  clk,
    input  rst,
    input  boton,
    output reg [N_LED-1:0] led,
    output reg pausa
);

// Sincronizador de dos biestables (s1, s2)
reg [1:0] s;
always @(posedge clk) begin
    if (rst) begin
        s <= 'b0;
    end else begin
        s <= {boton, s[0]};
    end
end

// Antirrebote que acepta el nuevo valor cuando s2 difiere de estable 2^M ciclos seguidos
reg [3:0] cr;
reg [1:0] estable;
reg previo;
always @(posedge clk) begin
    if (rst) begin
        cr <= 'b0;
        estable <= 'b0;
        previo <= 'b0;
    end else begin
        if (!s[1]) begin
            cr <= 'b0;
            estable <= s[0];
            previo <= 1'b0;
        end else if (cr == (1 << M) - 1) begin
            cr <= 'b0;
            estable <= s[0];
            previo <= 1'b0;
        end else begin
            cr <= cr + 1;
            if (!previo && estable) pausa <= ~pausa;
            previo <= estable;
        end
    end
end

// Divisor que da paso cada DIV ciclos
reg [3:0] cuenta;
reg tick;
always @(posedge clk) begin
    if (rst) begin
        cuenta <= 'b0;
        tick <= 1'b0;
    end else begin
        if (cuenta == DIV - 1) begin
            cuenta <= 'b0;
            tick <= 1'b1;
        end else begin
            cuenta <= cuenta + 1;
            tick <= 1'b0;
        end
    end
end

// Barrido que va y viene en los LED
reg [N_LED-1:0] led_int;
reg dir;
always @(posedge clk) begin
    if (rst) begin
        led_int <= 'b0;
        dir <= 1'b0;
    end else begin
        if (tick && !pausa) begin
            alto <= (led_int[N_LED-1] & 1);
            if (!dir && alto) begin
                dir <= 1'b1;
                led_int <= {1'b0, led_int[N_LED-2:0]};
            end else if (dir && led_int[0]) begin
                dir <= 1'b0;
                led_int <= {led_int[N_LED-2:0], 1'b0};
            end else if (!dir) begin
                led_int <= {led_int[N_LED-2:0], 1'b0};
            end else begin
                led_int <= {1'b0, led_int[N_LED-2:0]};
            end
        end
    end
end

// Puertos de salida
assign led = led_int;

reg [1:0] alto;
always @(posedge clk) begin
    if (rst) begin
        pausa <= 1'b0;
    end else begin
        if (!previo && estable) begin
            alto <= ~alto;
            pausa <= ~pausa;
        end
    end
end

// Agregar la señal s2 para sincronizar con el botón
reg [1:0] s2;
always @(posedge clk) begin
    if (rst) begin
        s2 <= 'b0;
    end else begin
        s2 <= {boton, s2[0]};
    end
end

// Agregar la señal paso para sincronizar con el botón
reg [1:0] paso;
always @(posedge clk) begin
    if (rst) begin
        paso <= 'b0;
    end else begin
        paso <= {boton, paso[0]};
    end
end

// Agregar la lógica para calcular la señal pausa
reg [3:0] cuenta_pausa;
always @(posedge clk) begin
    if (rst) begin
        cuenta_pausa <= 'b0;
    end else begin
        if (!paso[1]) begin
            cuenta_pausa <= 'b0;
        end else if (cuenta_pausa == DIV - 1) begin
            cuenta_pausa <= 'b0;
        end else begin
            cuenta_pausa <= cuenta_pausa + 1;
        end
    end
end

// Agregar la lógica para calcular la señal pausa
reg pausa_int;
always @(posedge clk) begin
    if (rst) begin
        pausa_int <= 1'b0;
    end else begin
        if (!paso[1]) begin
            pausa_int <= 1'b0;
        end else if (cuenta_pausa == DIV - 1) begin
            pausa_int <= ~pausa_int;
        end
    end
end

// Agregar la señal pausa a los puertos de salida
assign pausa = pausa_int;

endmodule
