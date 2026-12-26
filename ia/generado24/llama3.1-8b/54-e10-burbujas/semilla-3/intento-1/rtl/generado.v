module motor_burbujas(
    input  wire clk,
    input  wire rst,
    output reg [15:0] burbujas,

    // puertos compartidos con 54a-motor-red
    input  wire [P-1:0] entrada,
    output reg [NZ-1:0] salida,

    // otros puertos de la solución
    input  wire [Memoria-1:0] memoria,
    input  wire escritura,
    input  wire [palabras_entrada-1:0] palabras_entrada,
    input  wire [forma-1:0] forma,
    output reg [compila-1:0] compila,

    // salida del modelo de tiempos
    input  wire [lam-1:0] lam,
    input  wire [L_LIM-1:0] L_LIM
);

// reutilización de la función ciclos() del módulo 54a-motor-red
reg [ciclos-1:0] ciclos_sin_peso_actual;
reg [ciclos-1:0] ciclos_sin_peso_anterior;

assign salida = red.salida;

always @(posedge clk or negedge rst)
begin
    if (!rst)
        burbujas <= 0;
    else
        burbujas <= ciclos_sin_peso_actual;
end

// contador de burbujas (ciclos sin peso disponibles) en cada inferencia
reg [lam-1:0] cont_burbujas;

always @(posedge clk or negedge rst)
begin
    if (!rst || escritura)
        cont_burbujas <= 0;
    else
        cont_burbujas <= cont_burbujas + 1;
end

// calcular ciclos sin peso disponibles en cada ciclo de cálculo
always @(posedge clk or negedge rst)
begin
    if (!rst || escritura)
        ciclos_sin_peso_actual <= 0;
    else
    begin
        // calcular ciclos sin peso disponibles según el modelo de tiempos
        ciclos_sin_peso_actual <= (L_LIM - cont_burbujas) * NZ;
    end
end

// actualizar contador de burbujas al finalizar cada ciclo de cálculo
always @(posedge clk or negedge rst)
begin
    if (!rst || escritura)
        ciclos_sin_peso_anterior <= 0;
    else
        ciclos_sin_peso_anterior <= ciclos_sin_peso_actual;
end

// calcular burbujas según el modelo de tiempos y la salida del motor
always @(posedge clk or negedge rst)
begin
    if (!rst || escritura)
        burbujas <= 0;
    else
    begin
        // recuperar ciclos sin peso disponibles en la última inferencia
        if (ciclos_sin_peso_anterior < NZ)
            burbujas <= ciclos_sin_peso_anterior;
    end
end

// sincronizar compila según la salida del motor
always @(posedge clk or negedge rst)
begin
    if (!rst || escritura)
        compila <= 0;
    else
        compila <= red.compila;
end

endmodule // motor_burbujas
