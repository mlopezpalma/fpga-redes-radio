module motor_burbujas(
    // Entradas
    input  rst,       // Reset síncrono activo a nivel alto
    input  clk,       // Reloj
    input  val_sal,    // Salida válida
    input  [31:0]     NZ,      // Número de neuronas en la capa actual
    input  [31:0]     Memoria, // Latencia de memoria de pesos
    input  [31:0]     escrituras,
    input  [31:0]     palabras_entrada,
    input  [7:0]      forma,    // Formato de la entrada (1=matriz, 2=vector)
    input  [31:0]     ciclos,    // Ciclos de cálculo
    input  [31:0]     red,       // Red neuronal actual
    input  [31:0]     compila,   // Compilación (1 si se está compilando)
    input  [31:0]     lam,       // Latencia de memoria de pesos
    input  cfg_we      // Configuración escritura

    // Salidas
    output reg [15:0] burbujas,  // Ciclos de cálculo sin peso disponible de la última inferencia
    output reg [31:0] ciclos_sal   // Ciclos de cálculo con peso disponible de la última inferencia
);

// Registros internos
reg [15:0] cnt_burbujas; // Contador de burbujas

initial begin
    cnt_burbujas = 16'h0000;
end

always @(posedge clk) begin
    if (rst) begin
        cnt_burbujas <= 16'h0000;
    end else if (val_sal) begin
        // Actualiza el contador de burbujas con el segundo valor del modelo.ciclos()
        cnt_burbujas <= ciclos[31:16];
    end
end

assign burbujas = cnt_burbujas;

// Salida válida si se está compilando o la salida es válida
always @(posedge clk) begin
    if (rst) begin
        // Reset a cero la salida de ciclos_sal al inicio
        ciclos_sal <= 32'h00000000;
    end else if ((compila | val_sal)) begin
        ciclos_sal <= ciclos;
    end
end

endmodule
