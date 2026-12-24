module crc_paralelo (
    input  clk,
    input  rst,
    input  inicio,
    input  [7:0] dato,
    input  dato_val,
    output reg [31:0] crc,
    output residuo_ok
);

parameter W = 32;
parameter D = 8;

parameter POLY = 32'h04C11DB7;
parameter INIT = 32'hFFFFFFFF;
parameter XOROUT = 32'hFFFFFFFF;
parameter REFLEJADO = 1;
parameter RESIDUO = 32'hDEBB20E3;

reg [W-1:0] estado, base;

function refleja (v);
    input [W-1:0] v;
    reg [W-1:0] r;
    integer i;
    begin
        for (i = 0; i < W; i++) begin
            r[i] = v[W - 1 - i];
        end
        refleja = r;
    endfunction

function siguiente (s0, m);
    input [W-1:0] s0;
    input [7:0] m;
    reg [W-1:0] s;
    wire fb;
    begin
        if (REFLEJADO == 1) begin
            fb = s0[0] ^ m[0];
            s = {s0[W - 1], s0[W - 2 downto 1]};
            if (fb == 1'b1) s = s ^ refleja({POLY});
        end else begin
            fb = s0[W - 1] ^ m[D - 1];
            s = {s0[W - 2], s0[W - 3 downto 0]};
            if (fb == 1'b1) s = s ^ POLY;
        end
        siguiente = s;
    endfunction

always @(posedge clk)
begin
    base = INIT when (inicio == 1'b1) else estado;
    if (rst == 1'b1) begin
        estado <= INIT;
    end else if (dato_val == 1'b1) begin
        estado <= siguiente(base, dato);
    end else if (inicio == 1'b1) begin
        estado <= INIT;
    end
end

assign crc = {estado[W-1:8], estado[7:0]} ^ XOROUT;
assign residuo_ok = (estado == RESIDUO);

initial begin
    $readmemh("crc.hex", crc_paralelo_rom);
end

reg [31:0] crc_paralelo_rom;

endmodule
