// Importar bibliotecas
`include "common.svh"

module contador_seg #(
    parameter W = 32,
    parameter L = 16
) (
    input clk,
    input rst,
    output reg alto
);

reg [W-1:0] conteo;
reg [(W-L)-1:0] alta;
wire lleno;

always @(posedge clk)
begin
    if (rst == 1'b1)
        conteo <= 'd0;
    else
    begin
        conteo <= conteo + 1;
        lleno <= (conteo >= (2**(L-1)) && conteo < (2**W - 1));
    end

    alta <= conteo[(W-L)-1:0];
end

always @(posedge clk)
begin
    if (lleno == 'd1)
        alto <= alta;
end

endmodule
