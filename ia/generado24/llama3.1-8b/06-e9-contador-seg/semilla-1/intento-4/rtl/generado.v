// Contador partido: la secuencia es la misma que un contador de W bits,
// pero dividido en dos partes: baja de L bits y alta de W-L bits.
module contador_seg #(parameter W=32, parameter L=16) (
    input clk, rst,
    output alto
);

reg [W-1:0] count;
reg [(L-2):0] bajo;
reg [(W-L-2):0] alto_registrado;
reg  alto; // Declarar como reg

always @(posedge clk)
begin
    if (rst == 1'b1)
        begin
            count <= 'b0;
            bajo <= 'b0;
            alto_registrado <= 'b0;
            alto <= 1'b0; // Inicializa el bit alto al resetear.
        end
    else
    begin
        if (bajo == 2**(L-1) - 2)
            alto_registrado <= 1'b1;
        else
            alto_registrado <= 1'b0;

        count <= count + 1;
        bajo <= count[(L-2):0];

        // El bit alto se actualiza solo cuando el registro `alto_registrado` cambia.
        if (alto_registrado != alto_registrado)
            alto <= alto_registrado;
    end
end

assign output alto = (W-L-1 == 0 ? count[W-1] : alto_registrado); // Asignar a la salida.

endmodule
