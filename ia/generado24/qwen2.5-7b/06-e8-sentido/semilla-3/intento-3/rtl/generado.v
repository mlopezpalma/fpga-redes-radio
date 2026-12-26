module barrido_sentido #(parameter N_LED=6, parameter DIV=4, parameter M=3) (
    input wire clk,
    input wire rst,
    input wire boton,
    output reg [N_LED-1:0] led,
    output reg dir
);

reg s1, s2, estable, previo;
reg cr, pulso;
reg cuenta, tick;

integer m = M;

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
        dir <= 0;
        led <= {N_LED{1'b1}};
    end else begin
        s2 <= boton;
        
        // Sincronizador de dos biestables
        if (s2 == previo) begin
            cr <= 0;
        end else if (cr == (1 << m) - 1) begin
            estable <= s2;
            cr <= 0;
        end else begin
            cr <= cr + 1;
        end
        
        previo <= s2;
        
        // Antirrebote
        pulso <= (s2 && !previo);
        
        // Divisor de DIV ciclos
        if (cuenta == DIV - 1) begin
            cuenta <= 0;
            tick <= 1;
        end else begin
            cuenta <= cuenta + 1;
            tick <= 0;
        end
        
        // Barrido con sentido invertido por pulsación
        if (pulso && !tick) begin
            dir <= ~dir;
        end else if (tick) begin
            reg temp_led;
            temp_led = led >> (N_LED - 1);
            
            if (!dir && temp_led) begin
                dir <= 1;
                led <= led >> 1;
            end else if (dir && led[0]) begin
                dir <= 0;
                led <= led << 1;
            end else if (!dir) begin
                led <= {led[N_LED-2:0], 1'b0};
            end else begin
                led <= led >> 1;
            end
        end
    end
end

endmodule
