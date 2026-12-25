module barrido_sentido #(
    parameter N_LED = 6,
    parameter DIV = 4,
    parameter M = 3
)(
    input wire clk,
    input wire rst,
    input wire boton,
    output reg [N_LED-1:0] led,
    output reg dir
);
    reg s1, s2, estable, cr, pulso;
    reg [N_LED-1:0] cuenta, tick, led_int, previo_led;
    reg m_ciclos;

    // Antirrebote y sincronizador
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            s1 <= 0;
            s2 <= 0;
            estable <= 0;
            cr <= 0;
            pulso <= 0;
            cuenta <= 0;
            tick <= 0;
            led_int <= {N_LED{1'b1}};
            dir <= 0;
        end else begin
            // Antirrebote
            s2 <= boton;
            if (s2 == previo_led) begin
                cr <= 0;
            end else if (cr == m_ciclos - 1) begin
                estable <= s2;
                cr <= 0;
            end else begin
                cr <= cr + 1;
            end

            // Divisor
            if (cuenta == DIV - 1) begin
                cuenta <= 0;
                tick <= 1;
            end else begin
                cuenta <= cuenta + 1;
                tick <= 0;
            end

            // Barrido
            previo_led <= led_int;
            pulso <= (led_int[N_LED-1] && !previo_led[N_LED-1]);
            if (pulso) begin
                dir <= ~dir;
            end else if (tick == 1) begin
                if (!dir) begin
                    if (led_int[N_LED-1]) begin
                        led_int <= led_int >> 1;
                        dir <= 1;
                    end
                end else begin
                    if (led_int[0]) begin
                        led_int <= {1'b0, led_int[N_LED-1:1]};
                        dir <= 0;
                    end
                end
            end

            // Salidas
            led <= led_int;
        end
    end
endmodule
