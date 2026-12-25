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
reg [D-1:0] data_in;

assign data_in = dato;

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
    .dato(data_in),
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
    input [D-1:0] dato,
    input dato_val,
    output reg [W-1:0] crc,
    output residuo_ok
);
// Implementación del módulo CRC paralelo aquí
endmodule

module tb_crc32_d32;
    reg clk, rst, inicio;
    reg [31:0] dato;
    wire [31:0] crc;
    wire residuo_ok;

    crc32_d32 uut (
        .clk(clk),
        .rst(rst),
        .inicio(inicio),
        .dato(dato),
        .dato_val(1'b1),
        .crc(crc),
        .residuo_ok(residuo_ok)
    );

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
