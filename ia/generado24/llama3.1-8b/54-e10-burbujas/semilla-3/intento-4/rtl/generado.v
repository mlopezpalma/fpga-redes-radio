module motor_burbujas(
    input  wire clk,
    input  wire rst,

    // puertos compartidos con 54a-motor-red
    input  wire [P-1:0] entrada,
    output reg [NZ-1:0] salida,

    // otros puertos de la solución
    input  wire [Memoria-1:0] memoria,
    input  wire escritura,
    input  wire [palabras_entrada_nuevo-1:0] palabras_entrada,
    input  wire [forma_nueva-1:0] forma,
    output reg [compila_nuevo-1:0] compila,

    // salida del modelo de tiempos
    input  wire [lam_nuevo-1:0] lam,
    input  wire L_LIM,

    // salida del motor 54a-motor-red
    output reg red_salida,

    // salida burbujas
    output reg [15:0] burbujas
);

parameter P = 256; // tamaño de la entrada
parameter NZ = 16; // número de neuronas en capa oculta
parameter Memoria = 1024; // tamaño de memoria
parameter palabras_entrada_nuevo = 8; // número de palabras de entrada por neurona
parameter forma_nueva = 32; // tamaño de cada palabra de entrada
parameter lam_nuevo = 10; // latencia máxima
parameter ciclos_nuevo = 16; // número de ciclos en la red neuronal
parameter compila_nuevo = 8; // número de bits para representar el valor de compilación

reg [ciclos_nuevo-1:0] ciclos_sin_peso_actual;
reg [ciclos_nuevo-1:0] ciclos_sin_peso_anterior;

assign red_salida = red.salida;

always @(posedge clk or negedge rst)
begin
    if (!rst)
        burbujas <= 0;
    else
        burbujas <= ciclos_sin_peso_actual;
end

// contador de burbujas (ciclos sin peso disponibles) en cada inferencia
reg [lam_nuevo-1:0] cont_burbujas;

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
