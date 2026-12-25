// Modulo divisor.mv
module divisor(
    input clk,
    input rst,
    output reg led
);

parameter M = 13500000;
parameter B = $clog2(M);

reg [B-1:0] cuenta;

always @(posedge clk)
begin
    if (rst)
        begin
            cuenta <= 0;
            led <= 0; // Reset a cero la salida registrada
        end
    else
    begin
        cuenta <= cuenta + 1;
        if (cuenta == M - 1)
            led <= ~led; // Invierte el estado de led cuando cuenta llega a M-1
        else
            led <= 0;
    end
end

always @(posedge clk)
begin
    if (rst || cuenta == M - 1)
        cuenta <= 0;
end

endmodule
