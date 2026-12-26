module tiempo_muerto #(parameter D=50, parameter CW=6);
input wire clk, rst;
input wire pwm;
output reg alto = 0;
output reg bajo = 0;

reg [CW-1:0] counter = 0;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        alto <= 0;
        bajo <= 0;
        counter <= 0;
    end else begin
        if (pwm && !bajo) begin
            alto <= 1;
            counter <= D;
        end else if (!pwm && !alto) begin
            bajo <= 1;
            counter <= D;
        end else if (counter > 0) begin
            counter <= counter - 1;
        end
    end
end

assign alto = (pwm & (counter == D));
assign bajo = ((!pwm) & (counter == D));

endmodule

module tiempo_muerto_tb;
    reg clk, rst, pwm;
    wire alto, bajo;

    // Parámetros para el PWM
    parameter D = 50;
    parameter CW = 6;

    // Instanciando el módulo tiempo_muerto
    tiempo_muerto #(.D(D), .CW(CW)) uut (
        .clk(clk),
        .rst(rst),
        .pwm(pwm),
        .alto(alto),
        .bajo(bajo)
    );

    // Generación de clock
    always #5 clk = ~clk;

    // Simulación inicial
    initial begin
        // Inicialización del reloj y reset
        clk = 0;
        rst = 1;
        pwm = 0;

        // Esperar un ciclo para que el reset se active
        #20;
        rst = 0;

        // Simulación de algunos estados PWM
        #50; pwm = 1; // Cambio a alto
        #D+1; pwm = 0; // Espera D ciclos y cambia a bajo
        #D+1; pwm = 1; // Cambio a alto
        #D+1; pwm = 0; // Espera D ciclos y cambia a bajo

        // Fin de simulación
        #50;
        $finish;
    end

endmodule
