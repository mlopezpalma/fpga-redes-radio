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

reg prev_led_int;
always @(posedge clk) begin
    if (rst) begin
        prev_led_int <= 'b0;
    end else begin
        prev_led_int <= led_int;
    end
end

reg alto_reg;
always @(posedge clk) begin
    if (rst) begin
        alto_reg <= 1'b0;
    end else begin
        alto_reg <= (prev_led_int[N_LED-1] & 1);
    end
end

assign alto = alto_reg;

// Corrección para la segunda discrepancia con el modelo
reg prev_pausa;
always @(posedge clk) begin
    if (rst) begin
        prev_pausa <= 1'b0;
    end else begin
        // Si el botón no ha cambiado, se mantiene la pausa anterior
        if (!boton && !s[0]) begin
            pausa <= prev_pausa;
        end
    end
end

// Sincronización de los registros
reg [1:0] s_int;

always @(posedge clk) begin
    if (rst) begin
        s_int <= 'b0;
    end else begin
        s_int <= {boton, s[0]};
    end
end

assign pausa = (!s_int[1]) ? prev_pausa : ((cr == (1 << M) - 1) ? ~pausa : prev_pausa);

reg cr_reg;
always @(posedge clk) begin
    if (rst) begin
        cr_reg <= 'b0;
    end else begin
        cr_reg <= cr;
    end
end

assign pausa = (!s_int[1]) ? prev_pausa : ((cr_reg == (1 << M) - 1) ? ~pausa : prev_pausa);

reg cuenta_reg;
always @(posedge clk) begin
    if (rst) begin
        cuenta_reg <= 'b0;
    end else begin
        cuenta_reg <= cuenta;
    end
end

assign pausa = (!s_int[1]) ? prev_pausa : ((cuenta_reg == DIV - 1) ? ~pausa : prev_pausa);

endmodule
