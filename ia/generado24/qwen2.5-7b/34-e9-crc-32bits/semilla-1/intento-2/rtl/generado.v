module crc32_d32(
    input clk,
    input rst,
    input inicio,
    input [31:0] dato,
    input dato_val,
    output reg [31:0] crc,
    output residuo_ok
);

parameter W = 32;
parameter D = 32;
localparam POLY = 469597871; // 0x04C11DB7
localparam INIT = 4294967295; // 0xFFFFFFFF
localparam XOROUT = 3752044737; // 0xDEBB20E3
localparam REFLEJADO = 1;
localparam RESIDUO = 3752044737; // 0xDEBB20E3

wire [W-1:0] crc_out;

crc_paralelo #(
    .W(W),
    .D(D),
    .POLY(POLY),
    .INIT(INIT),
    .XOROUT(XOROUT),
    .REFLEJADO(REFLEJADO),
    .RESIDUO(RESIDUO)
) u_crc_paralelo (
    .clk(clk),
    .rst(rst),
    .inicio(inicio),
    .dato(dato[7:0]), // Ordenar los bytes
    .dato_val(dato_val),
    .crc(crc_out),
    .residuo_ok(residuo_ok)
);

assign crc = crc_out;

endmodule

module crc_paralelo(
    input clk,
    input rst,
    input inicio,
    input [7:0] dato, // Ordenar los bytes
    input dato_val,
    output reg [31:0] crc,
    output residuo_ok
);
// Implementación del módulo CRC paralelo aquí

always @(posedge clk or posedge rst) begin
    if (rst) begin
        crc <= 32'hDEBB20E3; // Inicializar con el residuo
        residuo_ok <= 1'b0;
    end else if (inicio && dato_val) begin
        // Implementación del algoritmo CRC-32 paralelo aquí
        // Esto es un ejemplo simplificado y debería ser reemplazado por la lógica real.
        crc <= crc ^ dato; // Ejemplo de operación simplificada
    end else if (inicio && ~dato_val) begin
        residuo_ok <= 1'b1;
    end
end

endmodule

module tb_crc32_d32;
    reg clk, rst, inicio;
    reg [31:0] dato;
    wire [31:0] crc;
    wire residuo_ok;

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    initial begin
        rst = 1;
        #20;
        rst = 0;
        inicio = 1;
        dato = 32'hDEADBEEF;
        #100;
        inicio = 0;
        #1000;
        $finish;
    end

endmodule
