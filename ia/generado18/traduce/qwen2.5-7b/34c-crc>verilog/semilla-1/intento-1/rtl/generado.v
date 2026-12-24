module crc_paralelo #
(
    parameter W         = 32,
    parameter D         = 8,
    parameter [W-1:0] POLY      = 32'h04C11DB7,
    parameter [W-1:0] INIT      = 32'hFFFFFFFF,
    parameter [W-1:0] XOROUT    = 32'hFFFFFFFF,
    parameter REFLEJADO = 1,
    parameter [W-1:0] RESIDUO   = 32'hDEBB20E3
) (
    input clk,
    input rst,
    input inicio,
    input [D-1:0] dato,
    input dato_val,
    output reg [W-1:0] crc,
    output reg residuo_ok
);

function refleja;
input  [W-1:0] v;
output [W-1:0] r;
r = {v[W-1], v[0+:W-2]};
endfunction

function siguiente;
input  [W-1:0] s0;
input  [D-1:0] m;
output [W-1:0] s;
s = s0;
for (genvar i = 0; i < D; i = i + 1) begin : gen_siguiente
    if (REFLEJADO == 1) begin
        wire fb = s[0] ^ m[i];
        assign s = {s[W-2:0], 0};
        if (fb) s = s ^ POLY;
    end else begin
        wire fb = s[W-1] ^ m[D-1-i];
        assign s = {0, s[W-2:0]};
        if (fb) s = s ^ P;
    end
end
endfunction

always @(posedge clk or posedge rst) begin
    if (rst) begin
        estado <= INIT;
    end else if (inicio) begin
        estado <= INIT;
    end else if (dato_val) begin
        estado <= siguiente(estado, dato);
    end
end

assign crc = estado ^ XOROUT;
assign residuo_ok = (estado == RESIDUO);

endmodule
