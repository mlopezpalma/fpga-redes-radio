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
parameter POLY = 32'd0x04C11DB7;
parameter INIT = 32'd0xFFFFFFFF;
parameter XOROUT = 32'd0xFFFFFFFF;
parameter REFLEJADO = 1;
parameter RESIDUO = 32'd0xDEBB20E3;

input clk;
input rst;
input inicio;
input [D-1:0] dato;
input dato_val;
output reg [W-1:0] crc;
output reg residuo_ok;

reg [W-1:0] estado;
reg [W-1:0] base;

initial begin
    $readmemh("crc_paralelo.hex", crc_paralelo__mem);
end

always @(posedge clk) begin
    if (rst == 1'b1) begin
        estado <= INIT;
    end else if (dato_val == 1'b1) begin
        base <= dato;
        estado <= {estado[W-2:0], 1'b0} ^ POLY when REFLEJADO == 1 else {1'b0, estado[D-2:0]};
        for (int i = D-1; i >= 0; i--) begin
            if (REFLEJADO == 1) begin
                estado <= estado ^ (base[0] ^ dato[i]);
                base <= {base[W-2:1], 1'b0};
            end else begin
                estado <= estado ^ (base[D-1-i] ^ dato[i]);
                base <= {1'b0, base[D-2:0]};
            end
        end
    end else if (inicio == 1'b1) begin
        estado <= INIT;
    end
end

assign crc = estado ^ XOROUT;
assign residuo_ok = (estado == RESIDUO);

endmodule
