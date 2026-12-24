module crc_paralelo (
    input  wire clk,
    input  wire rst,
    input  wire inicio,
    input  [D-1:0] dato,
    input  wire dato_val,
    output reg [W-1:0] crc,
    output reg residuo_ok
);

parameter W = 32;
parameter D = 8;

parameter POLY = 32'h04C11DB7;
parameter INIT = 32'hFFFFFFFF;
parameter XOROUT = 32'hFFFFFFFF;
parameter REFLEJADO = 1;
parameter RESIDUO = 32'hDEBB20E3;

reg [W-1:0] estado;
reg [W-1:0] base;

function refleja (v);
input [W-1:0] v;
output reg [W-1:0] r;
begin
    for (i = 0; i < W; i++) begin
        r[i] = v[W - 1 - i];
    end
end

function siguiente (s0, m);
input [W-1:0] s0;
input [D-1:0] m;
output reg [W-1:0] s;
reg fb;
begin
    for (i = 0; i < D; i++) begin
        if (REFLEJADO == 1) begin
            fb = s0[0] ^ m[i];
            s  = {s0[W - 1], s0[W - 2 downto 1]};
            if (fb == 1'b1) s = s ^ refleja(POLY);
        end else begin
            fb = s0[W-1] ^ m[D-1-i];
            s  = {s0[W - 2], s0[W - 3 downto 0]};
            if (fb == 1'b1) s = s ^ POLY;
        end
    end
end

always @(posedge clk)
begin
    base <= INIT when inicio == 1'b1 else estado;
    if (rst == 1'b1) begin
        estado <= INIT;
    end
    else if (dato_val == 1'b1) begin
        estado <= siguiente(base, dato);
    end
    else if (inicio == 1'b1) begin
        estado <= INIT;
    end
end

assign crc = estado ^ XOROUT;
assign residuo_ok = (estado == RESIDUO);

initial begin
    $readmemh("crc.hex", crc_paralelo__ram_data);
end

reg [W-1:0] crc_paralelo__ram_data [0:2**16];

endmodule
