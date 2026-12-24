module barrido (
    input  clk,
    input  rst,
    input  boton,
    output led,
    output pausa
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
            if (estable && !previo) pausa <= ~pausa;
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
reg [N_LED-1:0] led;
reg dir;
always @(posedge clk) begin
    if (rst) begin
        led <= 'b0;
        dir <= 1'b0;
    end else begin
        if (tick && !pausa) begin
            alto <= (led[N_LED-1] & 1);
            if (!dir && alto) begin
                dir <= 1'b1;
                led <= {1'b0, led[N_LED-2:0]};
            end else if (dir && led[0]) begin
                dir <= 1'b0;
                led <= {led[N_LED-2:0], 1'b0};
            end else if (!dir) begin
                led <= {led[N_LED-2:0], 1'b0};
            end else begin
                led <= {1'b0, led[N_LED-2:0]};
            end
        end
    end
end

// Puertos de salida
assign led = led;
assign pausa = pausa;

endmodule
