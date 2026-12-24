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
    input wire clk,
    input wire rst,
    input wire inicio,
    input wire [D-1:0] dato,
    input wire dato_val,
    output reg [W-1:0] crc,
    output reg residuo_ok
);

function refleja;
    input  [W-1:0] v;
    output logic [W-1:0] r;
    r = {v[W-1], v[0+:W-2]};
endfunction

function [W-1:0] siguiente;
    input  [W-1:0] s0;
    input  [D-1:0] m;
    output logic [W-1:0] s;

    always @(*) begin
        s = s0;
        for (int i = 0; i < D; i = i + 1) begin
            if (REFLEJADO == 1) begin
                wire fb = s[0] ^ m[i];
                if (fb) s = {s[W-2:0], 0} ^ POLY;
                else     s = {s[W-2:0], 0};
            end else begin
                wire fb = s[W-1] ^ m[D-1-i];
                if (fb) s = {0, s[W-2:0]} ^ P;
                else    s = {0, s[W-2:0]};
            end
        end
    end
endfunction

reg [W-1:0] estado;

always @(posedge clk or posedge rst) begin
    if (rst) estado <= INIT;
    else if (inicio) estado <= INIT;
    else if (dato_val) estado <= siguiente(estado, dato);
end

assign crc = estado ^ XOROUT;
assign residuo_ok = (estado == RESIDUO);

endmodule
