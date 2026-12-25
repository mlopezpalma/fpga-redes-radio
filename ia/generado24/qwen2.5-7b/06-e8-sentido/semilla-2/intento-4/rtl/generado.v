module barrido_sentido #(parameter N_LED=6, parameter DIV=4, parameter M=3) (input clk, input rst, input boton, output reg [N_LED-1:0] led, output reg dir);
    // Variables de estado
    reg s1, s2, estable, previo;
    reg cr, pulso;
    reg cuenta, tick;

    // Registro para el LED y dirección
    reg [N_LED-1:0] led_reg;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            s1 <= 0;
            s2 <= 0;
            estable <= 0;
            previo <= 0;
            cr <= 0;
            pulso <= 0;
            cuenta <= 0;
            tick <= 0;
            led_reg <= {N_LED{1'b0}};
            dir <= 0;
        end else begin
            // Sincronizador y antirrebote
            s2 <= boton;
            if (previo == estable) begin
                cr <= 0;
            end else if (cr == (1 << M) - 1) begin
                estable <= s2;
                cr <= 0;
            end else begin
                cr <= cr + 1;
            end
            previo <= estable;
            pulso <= (estable && !previo);
            
            // Divisor
            if (cuenta == DIV - 1) begin
                cuenta <= 0;
                tick <= 1;
            end else begin
                cuenta <= cuenta + 1;
                tick <= 0;
            end
            
            // Barrido
            if (pulso || tick) begin
                dir <= ~dir;
            end

            if (tick && !pulso) begin
                if (!dir && led_reg[N_LED-1]) begin
                    led_reg <= {led_reg[N_LED-2:0], 1'b0};
                end else if (dir && led_reg[0]) begin
                    led_reg <= {1'b0, led_reg[N_LED-1:1]};
                end else if (!dir) begin
                    led_reg <= {1'b0, led_reg[N_LED-1:1]};
                end else begin
                    led_reg <= {led_reg[N_LED-2:0], 1'b0};
                end
            end

            dir <= (tick && pulso ? ~dir : dir);
        end
    end
    
    assign led = led_reg;
endmodule
