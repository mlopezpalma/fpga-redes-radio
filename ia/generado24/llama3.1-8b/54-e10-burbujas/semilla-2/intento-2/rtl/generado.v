module motor_burbujas(
    input  rst,         // reset síncrono activo a nivel alto
    input  clk,         // reloj
    input  val_sal,      // válido con salidas
    output reg burbujas, // ciclos de cálculo sin peso disponible de la última inferencia
    input  P,            // palabras de entrada por palabra de salida
    input  NZ,           // número de entradas no-zeros
    input  Memoria,      // latencia de memoria de pesos (en ciclos)
    input  [1:0] escrituras,   // latencias de escritura en la memoria de pesos
    input  palabras_entrada, // total de palabras de entrada
    input  forma,        // forma del array de salidas (1: columna, 0: fila)
    output reg [15:0] ciclos // ciclos de cálculo sin peso disponible de la última inferencia
);

reg [31:0] L; // latencia de memoria de pesos (en ciclos)

always @(posedge clk) begin
    if (rst) begin
        burbujas <= 0;
        ciclos <= 0;
    end else begin
        L <= Memoria + escrituras[1];
        if (L > NZ) begin
            ciclos <= 16'd65535; // máximo valor posible
        end else begin
            ciclos <= {NZ, L};
        end

        if (!val_sal) begin
            burbujas <= 0;
        end else begin
            burbujas <= ciclos[15:0];
        end
    end
end

endmodule
