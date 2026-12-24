// barrido.v

module barrido(
    input  clk,
    input  boton,
    output led,
    output pausa
);

parameter N_LED = 6;
parameter DIV = 4;
parameter M = 3;

reg [N_LED:0] led;
reg pausa;
reg [M:0] cr;
reg previo;
reg dir;
reg [DIV:0] cuenta;
reg tick;
reg s1, s2, estable;
reg rst;

always @ (posedge clk) begin
    if (!rst) begin
        rst <= 1'b1;
        led <= 1'b0;
        pausa <= 1'b0;
        cr <= 0;
        previo <= 0;
        dir <= 0;
        cuenta <= 0;
        tick <= 0;
        s1 <= 1'b0;
        s2 <= 1'b0;
        estable <= 1'b0;
    end else begin
        // sincronizador y antirrebote
        s1 <= boton;
        s2 <= s1;
        if (s2 != estable) begin
            cr <= 0;
        end else if (cr == (M + 1)'d(1 << M)) begin
            estable <= s2;
            cr <= 0;
        end else begin
            cr <= cr + 1'b1;
        end

        // divisor
        if (cuenta == DIV - 1) begin
            cuenta <= 0;
            tick <= 1'b1;
        end else begin
            cuenta <= cuenta + 1'b1;
            tick <= 0;
        end

        // barrido
        if (tick && !pausa) begin
            alto <= (led >> (N_LED - 1)) & 1'b1;
            if (!dir && alto) begin
                dir <= 1'b1;
                led <= led >> 1;
            end else if (dir && led[0]) begin
                dir <= 0;
                led <= led << 1;
            end else if (!dir) begin
                led <= led << 1;
            end else begin
                led <= led >> 1;
            end
        end

        // pausa
        if (estable && !previo) begin
            pausa <= ~pausa;
        end
    end
end

assign led = led[N_LED-1:0];
assign pausa = pausa;

initial begin
    rst <= 1'b1;
    boton <= 1'b0;
end

endmodule

// barrido_env.v

module barrido_env(
    input  clk,
    input  rst,
    output led,
    output pausa
);

barrido u_barrido(
    .clk(clk),
    .rst(rst),
    .boton(boton),
    .led(led),
    .pausa(pausa)
);

endmodule

// barrido.cst

module top(
    input  clk,
    input  rst,
    output led,
    output pausa
);

barrido_env u_barrido_env(
    .clk(clk[4]), // reloj de 27 MHz en la patilla 4
    .rst(rst),
    .led(led),
    .pausa(pausa)
);

endmodule
