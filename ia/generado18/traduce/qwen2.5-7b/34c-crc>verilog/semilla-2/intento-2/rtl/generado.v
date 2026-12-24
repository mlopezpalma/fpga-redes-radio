module crc_paralelo #(
    parameter W         = 32,
    parameter D         = 8,
    parameter POLY      = 40'h04C11DB7,
    parameter INIT      = 32'hFFFFFFFF,
    parameter XOROUT    = 32'hFFFFFFFF,
    parameter REFLEJADO = 1,
    parameter RESIDUO   = 32'hDEBB20E3
) (
    input  wire clk,
    input  wire rst,
    input  wire inicio,
    input  wire [D-1:0] dato,
    input  wire dato_val,
    output reg [W-1:0] crc,
    output reg residuo_ok
);

function refleja;
    input [W-1:0] v;
    output reg [W-1:0] r;
    integer i;
    for (i = 0; i < W; i = i + 1) begin
        r[i] = v[W - 1 - i];
    end
    refleja = r;
endfunction

function [W-1:0] siguiente;
    input [W-1:0] s0;
    input [D-1:0] m;
    output reg [W-1:0] s;
    reg fb;
    integer i;
    for (i = 0; i < D; i = i + 1) begin
        if (REFLEJADO == 1) begin
            fb = s0[0] ^ m[i];
            s = {s0[W-2:0], 1'b0};
            if (fb) begin
                s = s ^ POLY;
            end
        end else begin
            fb = s0[W-1] ^ m[D-1-i];
            s = {W{1'b0}} ^ s0[W-1:1];
            if (fb) begin
                s = s ^ POLY;
            end
        end
    end
    siguiente = s;
endfunction

reg [W-1:0] estado;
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
