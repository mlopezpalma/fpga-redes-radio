// Ejercicio 9: el CRC-32 de Ethernet con 32 bits por ciclo (D = 32). Mismo
// módulo que 34c; solo cambia el parámetro. El byte 0 va en dato[7:0].
module crc32_d32 (
    input  wire        clk,
    input  wire        rst,
    input  wire        inicio,
    input  wire [31:0] dato,
    input  wire        dato_val,
    output wire [31:0] crc,
    output wire        residuo_ok
);
    crc_paralelo #(.D(32)) u (
        .clk(clk), .rst(rst), .inicio(inicio), .dato(dato),
        .dato_val(dato_val), .crc(crc), .residuo_ok(residuo_ok)
    );
endmodule
