module histograma #(parameter B=10, parameter W=18) (input clk, rst, val, dato, lee, dir, output reg [W-1:0] cuenta, output reg val_cuenta, output reg listo);

    // BRAM para almacenar el histograma
    reg [B-1:0][W-1:0] mem;
    // Registro intermedio
    reg [B-1:0] ptr;
    reg borrando;

    always @(posedge clk) begin
        if (rst) begin
            ptr <= 0;
            borrando <= 1;
            listo <= 0;
            val_cuenta <= 0;
        end else if (borrando) begin
            // Borrado de la memoria en cada ciclo hasta que se complete
            ptr <= ptr + 1;
            if (ptr == (1 << B) - 1) begin
                borrando <= 0;
                listo <= 1;
            end
        end else if (val && dir < 2**B) begin
            // Actualización del histograma
            mem[dir] <= dato > 2**(W-1) ? 2**(W-1) : dato + mem[dir];
            val_cuenta <= 1;
            ptr <= dir;
        end else if (lee && ptr < 2**B) begin
            // Lectura del histograma
            listo <= 3;
            val_cuenta <= mem[ptr];
            ptr <= ptr + 1;
        end
    end

endmodule
