// PWM centrado (contador arriba/abajo) con tiempo muerto para un medio puente.
// Periodo: 2*per ciclos; ciclo de trabajo c/per, c de 0 a per. El valor nuevo
// de ciclo se carga en el pico del triángulo, lejos del pulso, que está
// centrado en el valle. inicio marca el valle: el centro del pulso alto.
module pwm_centrado #(
    parameter W = 12               // bits del contador
) (
    input  wire         clk,
    input  wire         rst,
    input  wire [W-1:0] per,       // medio periodo en ciclos (>= 2)
    input  wire [W-1:0] ciclo,     // ancho: c ciclos a cada lado del valle
    input  wire [7:0]   tm,        // tiempo muerto en ciclos
    output reg          alto,      // interruptor de arriba
    output reg          bajo,      // interruptor de abajo
    output reg          inicio     // un ciclo en el valle
);
    reg [W-1:0] cnt, c_act;
    reg         sube, p_ant;
    reg [7:0]   desde;             // ciclos desde el último cambio de p
    wire        p = cnt < c_act;   // PWM sin tiempo muerto

    always @(posedge clk) begin
        if (rst) begin
            cnt <= 0;  sube <= 1'b1;  c_act <= 0;
        end else if (sube) begin
            if (cnt == per - 1) begin
                sube  <= 1'b0;     // el pico se repite un ciclo
                c_act <= ciclo;    // carga sombra en el pico
            end else
                cnt <= cnt + 1'b1;
        end else begin
            if (cnt == 0)
                sube <= 1'b1;      // el valle se repite un ciclo
            else
                cnt <= cnt - 1'b1;
        end
    end

    // tiempo muerto: cada salida se enciende tm ciclos después de que p cambie
    always @(posedge clk) begin
        if (rst) begin
            p_ant <= 1'b0;  desde <= 8'd0;
            alto <= 1'b0;  bajo <= 1'b0;  inicio <= 1'b0;
        end else begin
            p_ant  <= p;
            desde  <= (p != p_ant) ? 8'd1 : (desde == 8'hFF ? desde : desde + 1'b1);
            alto   <=  p & (p == p_ant) & (desde >= tm);
            bajo   <= ~p & (p == p_ant) & (desde >= tm);
            inicio <= ~sube & (cnt == 0);
        end
    end
endmodule
