module barrido #(parameter N_LED=6, parameter DIV=4, parameter M=3) (
    input wire clk,
    input wire rst,
    output reg [N_LED-1:0] led,
    output reg pausa,
    input wire [N_LED-1:0] led_in,
    input wire boton
);

reg [M-1:0] cr_reg;
reg [DIV-1:0] cuenta;
reg tick;
reg dir;
reg [N_LED-1:0] led_reg;

// Sincronizador y antirrebote
reg s1;
reg s2;
reg estable;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        s1 <= 0;
        s2 <= 0;
        estable <= 0;
        cr_reg <= 0;
        cuenta <= 0;
        tick <= 0;
        dir <= 0;
        led_reg <= {N_LED{1'b1}};
    end else begin
        // Sincronizador y antirrebote
        s2 <= boton;
        if (cr_reg == 'd0) cr_reg <= s2;
        else if ((cr_reg + 1) == 'd0) cr_reg <= s2;
        else cr_reg <= cr_reg + 1;

        // Divisor
        if (cuenta == DIV-1) begin
            cuenta <= 0;
            tick <= 1;
        end else begin
            cuenta <= cuenta + 1;
            tick <= 0;
        end

        // Barrido
        if (tick && !pausa) begin
            if (dir) led_reg <= led_reg >> 1;
            else led_reg <= (led_reg << 1) & {N_LED{1'b1}};
        end

        // Salidas
        estable <= cr_reg == 'd0;

        // Asignar valores a las señales de salida
        led <= led_reg;
        pausa <= tick && !estable;
    end
end

// Inicialización del sincronizador y antirrebote
always @(posedge clk or posedge rst) begin
    if (rst) begin
        s1 <= 0;
        s2 <= 0;
    end else begin
        s1 <= s2;
        if (cr_reg == 'd0) cr_reg <= s2;
        else if ((cr_reg + 1) == 'd0) cr_reg <= s2;
        else cr_reg <= cr_reg + 1;

        if (s2 && !estable) cr_reg <= 'd0;
    end
end

endmodule

module envoltorio_barrido;
    reg clk;
    reg rst;
    wire [5:0] led;
    reg [5:0] led_in;
    reg boton;

    // Instanciación del módulo barrido
    barrido #(.N_LED(6), .DIV(4), .M(3)) uut (
        .clk(clk),
        .rst(rst),
        .led(led),
        .pausa(),
        .s1(),
        .s2(),
        .estable(),
        .cr(),
        .boton(boton)
    );

    // Configuración del reloj
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 10ns period
    end

    // Simulación de reset
    initial begin
        rst = 1;
        #20;
        rst = 0;
    end

    // Inicialización de las señales de entrada
    initial begin
        led_in = 6'b000001; // Iniciar con un solo LED encendido
        botton = 0;         // Botón inicialmente inactivo
    end

    // Simulación principal
    initial begin
        #250; // Esperar un tiempo suficiente para que el sistema se estabilice
        $finish;
    end
endmodule
