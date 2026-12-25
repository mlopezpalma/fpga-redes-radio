module crc32_d32(
    input  wire clk,
    input  wire rst,
    input  wire inicio,
    input  [31:0] dato,
    output reg [31:0] crc,
    output reg residuo_ok
);

parameter W = 32;
parameter D = 8;

reg [W-1:0] crc_int;
wire [D-1:0] dato_d;

always @(posedge clk) begin
    if (rst) begin
        crc_int <= 32'hFFFFFFFF; // Inicialización de CRC
    end else if (inicio) begin
        crc_int <= dato[31:24];
    end else begin
        crc_int <= crc_int ^ ({D{dato_d[D-1], dato_d[D-2], dato_d[D-3], dato_d[D-4]}} ^ 0x04C11DB7);
    end
end

assign crc = crc_int;

always @(posedge clk) begin
    if (rst) begin
        residuo_ok <= 1'b0;
    end else if (inicio) begin
        residuo_ok <= 1'b0;
    end else if (crc_int == 32'hDEBB20E3) begin // Valor de RESIDUO
        residuo_ok <= 1'b1;
    end
end

// Instancia del módulo CRC paralelo
module crc_paralelo(
    input  wire clk,
    input  wire rst,
    input  wire inicio,
    input  [D-1:0] dato,
    input  [W-1:0] init,
    output reg [W-1:0] crc_out,
    output reg [W-1:0] residuo
);

reg [W-1:0] crc_int_par;

always @(posedge clk) begin
    if (rst) begin
        crc_int_par <= init;
    end else if (inicio) begin
        crc_int_par <= dato[31:24];
    end else begin
        crc_int_par <= crc_int_par ^ ({D{dato[D-1], dato[D-2], dato[D-3], dato[D-4]}} ^ 0x04C11DB7);
    end
end

assign crc_out = crc_int_par;

always @(posedge clk) begin
    if (rst) begin
        residuo <= 32'h00000000;
    end else if (inicio) begin
        residuo <= 32'h00000000;
    end else if (crc_int_par == 32'hDEBB20E3) begin // Valor de RESIDUO
        residuo <= crc_int_par;
    end
end

endmodule

// Instancia del módulo CRC paralelo
crc_paralelo crc_inst(
    .clk(clk),
    .rst(rst),
    .inicio(inicio),
    .dato(dato_d), // Ordenar los bytes en dato
    .init(32'hFFFFFFFF), // Inicialización de CRC
    .crc_out(crc),
    .residuo(residuo_ok)
);

endmodule
