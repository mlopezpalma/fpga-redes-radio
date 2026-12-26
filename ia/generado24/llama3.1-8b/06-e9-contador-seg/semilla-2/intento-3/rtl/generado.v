// Contador de W bits partido en dos partes: una baja de L bits y una alta de W-L bits
module contador_seg #(
    parameter W = 32,
    parameter L = 16
) (
    input clk,
    input rst, // Síncrono, activo alto
    output reg [(W-1):0] conteo,
    output reg alta // Bit (W-1) del conteo
);

reg lleno; // Aviso cuando la baja vuelve a 0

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
        alta <= conteo[W-1];
end

assign alto = alta;

endmodule
