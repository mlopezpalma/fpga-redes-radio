module crc_paralelo(
    input  wire        rst,
    input  wire        clk,
    input  wire [W-1:0]data_in,
    output reg         crc_out,
    output reg         residuo_ok,
    parameter W = 16, // Ancho del CRC en bits
    parameter POLY = {1'b1, 1'b0, 1'b1}, // Polinomio genérico de CRC (X^W + 1)
    parameter INIT = 0, // Valor inicial del CRC
    parameter XOROUT = 0, // Valor a xor con el estado en cada ciclo
    parameter D = 16, // Número de bits de mensaje por ciclo
    parameter REFLEJADO = 0 // Si es 1, el bit 0 de cada palabra entra primero y el registro desplaza a la derecha con POLY reflejado
);

reg [W-1:0] estado; // Estado del LFSR

// Inicialización del CRC al resetear
always @(posedge rst)
    estado <= INIT;

// Función LFSR para calcular el siguiente estado del CRC en cada ciclo
function [W-1:0] lfsr (input [W-1:0] estado, input [W-1:0] poly);
    reg [W-1:0] resultado;
    for (integer i = 0; i < W; i++) {
        if (poly[i] == 1) { // Si el bit i del polinomio es 1
            resultado[W-1-i] = ~estado[W-1-i]; // Invierte el valor en ese bit
        }
    }
    lfsr = resultado;
endfunction

// Procesamiento del mensaje y cálculo del CRC
always @(posedge clk)
begin
    if (rst == 0) begin
        estado <= INIT; // Si no está reseteado, inicializa el estado con el valor de INIT
    end else begin
        // Cada ciclo procesa D bits del mensaje
        for (integer i = 0; i < D; i++) begin
            if (REFLEJADO == 1) begin
                estado <= {estado[W-2:0], data_in[i]};
            end else begin
                estado <= {data_in[D-1-i], estado[W-1:D-1-i]};
            end
        end

        // Aplica el polinomio genérico de CRC al estado actual
        for (integer i = 0; i < W; i++) {
            if (POLY[i] == 1) { // Si el bit i del polinomio es 1
                stato <= lfsr(estado, POLY);
            }
        }

        // Calcula el CRC en cada ciclo
        crc_out <= estado ^ XOROUT;
    end

    // Compara si el residuo está dentro de los límites permitidos para un valor válido del CRC
    if (estado == 0) begin
        residuo_ok <= 1'b1;
    end else begin
        residuo_ok <= 1'b0;
    end
end

// Constante que representa el residuo en un estado válido del CRC
parameter RESIDUO = {W{1'b0}};

endmodule
