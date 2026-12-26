// Contador partido en dos mitades: baja y alta.
module contador_seg #(parameter W=32, parameter L=16) (
    input  clk,
    input  rst,
    output reg [(W-1):0] bajo,
    output reg [(W-1):0] alto
);

    // Registro de aviso para la alta cuando la baja desborda.
    reg lleno = 0;

    // Contador libre de W bits.
    reg [(W-1):0] contador;

    always @(posedge clk) begin
        if (rst) begin
            bajo <= 0;
            alto <= 0;
            contador <= 0;
            lleno <= 0;
        end else begin
            // Contador libre de W bits.
            contador <= contador + 1;

            // Aviso para la alta cuando la baja desborda (2^L - 2).
            if ((contador >= (1 << L)) && (!lleno)) begin
                lleno <= 1;
            end

            // La alta suma un ciclo a la baja en el próximo ciclo.
            if (lleno) begin
                bajo <= bajo + 1;

                // Lleno se desactiva cuando la baja vuelve a 0.
                if ((bajo == 0) && ((contador != (1 << L)) || lleno)) begin
                    lleno <= 0;
                end

                // La alta suma un ciclo más.
                alto <= contador >> (W - L);
            end else begin
                bajo <= contador >> (W - L);

                // La alta es el bit más a la derecha del contador.
                alto <= contador[(W-1):L];
            end
        end
    end

endmodule
