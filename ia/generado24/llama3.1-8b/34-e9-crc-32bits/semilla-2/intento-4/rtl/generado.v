module crc32_d32(
  input clk,
  input rst,
  input inicio,
  input [31:0] dato,
  output reg dato_val,
  output reg [31:0] crc,
  output reg residuo_ok
);

parameter W = 32;
parameter D = 4; // 32 bits por ciclo, ordenados en dato
parameter POLY = 32'h04C11DB7;
parameter INIT = 32'hFFFFFFFF;
parameter XOROUT = 32'hFFFFFFFF;
parameter REFLEJADO = 1;
parameter RESIDUO = 24'd21307491;

module crc_paralelo(
  input clk,
  input rst,
  input inicio,
  input [D-1:0] datos,
  output reg [W-1:0] CRC
);

reg [W-1:0] CRC_int;
reg [D-1:0] datos_int;

always @(posedge clk)
begin
  if (rst)
    CRC_int <= INIT;
  else if (inicio)
    CRC_int <= CRC_int ^ POLY;
end

always @(posedge clk)
begin
  if (rst)
    datos_int <= {D{1'b0}};
  else if (inicio)
    datos_int <= dato[D-1:0];
end

always @(posedge clk)
begin
  if (rst)
    crc <= INIT;
  else if (inicio)
    crc <= CRC_int ^ XOROUT;
end

assign crc_paralelo.CRC = CRC_int;

crc_paralelo crc_module(
  .clk(clk),
  .rst(rst),
  .inicio(inicio),
  .datos(dato[D-1:0]),
  .CRC(CRC_int)
);

// Compara el residuo calculado con el esperado
always @(posedge clk)
begin
  if (rst)
    residuo_ok <= 0;
  else if (inicio)
    residuo_ok <= CRC_int == RESIDUO;
end

endmodule
