module barrido_sentido(
    input clk,
    input rst_n,
    input boton,
    output reg led [5:0],
    output reg dir
);

// Sincronizador de dos biestables
reg s1, s2;

always @(posedge clk) begin
    if (!rst_n)
        s1 <= 0;
    else
        s1 <= s2;
end

always @(posedge clk) begin
    if (!rst_n)
        s2 <= 0;
    else
        s2 <= boton;
end

// Antirrebote de 2^M ciclos quieto
reg [3:0] cr;

parameter M = 3;

always @(posedge clk) begin
    if (s1 && s2)
        cr <= cr + 1;
    else if (!cr[3])
        cr <= 0;
end

// Divisor de DIV ciclos
reg [4:0] cuenta;

parameter DIV = 4;

always @(posedge clk) begin
    if (cuenta == DIV - 1)
        cuenta <= 0;
    else
        cuenta <= cuenta + 1;
end

// Barrido y sentido
reg pulso, tick;
reg [5:0] led_previo;
reg dir_previo;

always @(posedge clk) begin
    if (!rst_n) begin
        pulso <= 0;
        tick <= 0;
        led <= 1;
        dir <= 0;
    end else begin
        // Sincronizador y antirrebote
        pulso <= s2 && !s1;
        cr <= cr + 1;
        if (cr == (1 << M) - 1)
            cr <= 0;

        // Divisor
        tick <= cuenta == DIV - 1 ? 1 : 0;

        // Barrido y sentido
        if (pulso)
            dir <= ~dir_previo; // Corregido aquí
        else if (tick) begin
            reg [5:0] alto;
            alto[5] = led_previo[5];
            alto[4:0] = {led_previo[4], led_previo[3:0]};
            if (!dir_previo && alto)
                dir <= 1, led <= {1'b0, led_previo[4:1]};
            else if (dir_previo && led_previo & 1)
                dir <= 0, led <= {led_previo << 1, 1'b0};
            else if (!dir_previo)
                led <= {led_previo << 1, 1'b0};
            else
                led <= {1'b0, led_previo >> 1};
        end

        // Actualizar registros
        led_previo <= led;
        dir_previo <= dir;
    end
end

always @(posedge clk) begin
    if (!rst_n)
        s2 <= 0;
    else
        s2 <= boton;
end

endmodule
