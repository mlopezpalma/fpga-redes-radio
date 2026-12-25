// Contador partido: la secuencia es la misma que un contador de W bits,
// pero dividido en dos partes: baja de L bits y alta de W-L bits.
module contador_seg #(parameter W=32, parameter L=16) (
    input clk, rst,
    output alto
);

reg [W-1:0] count;
reg [(L-2):0] bajo;
reg [(W-L-2):0] alto_registrado;

always @(posedge clk)
begin
    if (rst == 1'b1)
        begin
            count <= 'b0;
            bajo <= 'b0;
            alto_registrado <= 'b0;
        end
    else
    begin
        count <= count + 1;
        bajo <= count[(L-2):0];
        if (count >= 2**(L-1) - 2)
            alto_registrado <= 1'b1;
        else
            alto_registrado <= 1'b0;
    end
end

assign alto = (W-L-1 == 0 ? count[W-1] : alto_registrado);

endmodule
