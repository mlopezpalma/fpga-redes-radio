module crc32_d32(
    input  wire clk,
    input  wire rst,
    input  wire inicio,
    input  [31:0] dato,
    output reg [31:0] crc,
    output reg residuo_ok
);

// Definición del módulo CRC paralelo
module crc_paralelo(
    input  wire clk,
    input  wire rst,
    input  wire inicio,
    input  [D-1:0] dato,
    input  [W-1:0] init,
    output reg [W-1:0] crc_out,
    output reg [W-1:0] residuo
);

parameter W = 32;
parameter D = 32;
parameter POLY = 0x04C11DB7;
parameter INIT = 0xFFFFFFFF;
parameter XOROUT = 0xFFFFFFFF;
parameter REFLEJADO = 1;
parameter RESIDUO = 0xDEBB20E3;

reg [W-1:0] crc_int;

always @(posedge clk) begin
    if (rst) begin
        crc_int <= INIT;
    end else if (inicio) begin
        crc_int <= dato[31:0];
    end else begin
        crc_int <= crc_int ^ ({D{dato[D-1], dato[D-2], dato[D-3], dato[D-4]}} ^ POLY);
    end
end

assign crc = crc_int;

always @(posedge clk) begin
    if (rst) begin
        residuo_ok <= 1'b0;
    end else if (inicio) begin
        residuo_ok <= 1'b0;
    end else if (crc_int == RESIDUO) begin
        residuo_ok <= 1'b1;
    end
end

endmodule

// Instancia del módulo CRC paralelo
crc_paralelo crc_inst(
    .clk(clk),
    .rst(rst),
    .inicio(inicio),
    .dato({dato[31:24], dato[23:16], dato[15:8], dato[7:0]}), // Ordenar los bytes en dato
    .init(INIT),
    .crc_out(crc),
    .residuo(residuo_ok)
);

endmodule
