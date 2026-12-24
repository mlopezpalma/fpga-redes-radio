// CRC paralelo en VHDL-2008: la misma entidad y el mismo ciclo a ciclo que crc.v.
module crc_paralelo (
    clk,
    rst,
    inicio,
    dato,
    dato_val,
    crc,
    residuo_ok
);

parameter W = 32;
parameter D = 8;
parameter POLY = 32'h04C11DB7;
parameter INIT = 32'hFFFFFFFF;
parameter XOROUT = 32'hFFFFFFFF;
parameter REFLEJADO = 1;
parameter RESIDUO = 32'hDEBB20E3;

input clk;
input rst;
input inicio;
input [D-1:0] dato;
input dato_val;
output reg [W-1:0] crc;
output reg residuo_ok;

reg [W-1:0] estado;

initial begin
    $readmemh("crc_paralelo.hex", crc_paralelo__mem);
end

always @(posedge clk) begin
    if (rst == 1'b1) begin
        estado <= INIT;
    end else if (dato_val == 1'b1) begin
        reg [W-1:0] tmp;
        tmp = dato;
        for (int i = D-1; i >= 0; i--) begin
            if (REFLEJADO == 1) begin
                tmp = {tmp[W-2:1], 1'b0} ^ (dato[0] ^ tmp[i]);
                tmp = (tmp ^ POLY) | tmp when (tmp[0] ^ dato[i]) else tmp;
            end else begin
                tmp = {1'b0, tmp[D-2:0]} ^ (dato[D-1-i] ^ tmp[D-1]);
                tmp = (tmp ^ POLY) | tmp when (dato[D-1-i] ^ tmp[D-1]) else tmp;
            end
        end
        estado <= tmp;
    end else if (inicio == 1'b1) begin
        estado <= INIT;
    end
end

assign crc = estado ^ XOROUT;
assign residuo_ok = (estado == RESIDUO);

endmodule
