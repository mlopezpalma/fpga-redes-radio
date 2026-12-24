module histograma #(parameter B = 10, W = 18) (
    input clk,
    input rst,
    input val,
    input [B-1:0] dato,
    input lee,
    input [B-1:0] dir,
    output reg cuenta [W-1:0],
    output reg val_cuenta,
    output reg listo
);

reg [B-1:0] ptr;
reg borrando, listo, v1, r1, vw, nw;
reg q, a1;

// Memoria BRAM (lectura síncrona)
reg [W-1:0] mem [1 << B - 1:0];

initial begin
    // Inicializar memoria con ceros
    for (int i = 0; i < (1 << B); i++) begin
        mem[i][W-1:0] = 0;
    end
end

always @(posedge clk) begin
    if (rst) begin
        borrando <= 1'b1;
        ptr <= 0;
        listo <= 1'b0;
        v1 <= 1'b0;
        r1 <= 1'b0;
        vw <= 1'b0;
        nw <= 0;
        q <= 0;
        a1 <= 0;
    end else begin
        // Parte combinacional (valores antes del flanco)
        fwd <= (vw == 1'b1 && aw == a1);
        viejo <= nw if (fwd) else q;
        nuevo <= (MAX if (viejo == MAX) else viejo + 1);
        we <= (borrando == 1'b1 || v1 == 1'b1);
        wa <= ptr if (borrando == 1'b1) else a1;
        wd <= 0 if (borrando == 1'b1) else nuevo;
        ra <= dato if (!val) else dir;

        // Flanco: memoria (lectura del valor anterior)
        q <= mem[ra][W-1:0];
        if (we) begin
            mem[wa][W-1:0] <= wd;
        end

        // Actualizar registros
        a1 <= ra;
        v1 <= val && listo;
        r1 <= lee && !val && listo;
        aw <= wa;
        nw <= wd;
        vw <= we;
        cuenta <= viejo;
        val_cuenta <= r1;

        // Borrado de la memoria
        if (borrando == 1'b1) begin
            ptr <= ptr + 1;
            if (ptr == (1 << B) - 1) begin
                borrando <= 0;
                listo <= 1;
            end
        end

        // Actualizar salida
        if (listo == 1'b1 && !val) begin
            val_cuenta <= 1'b0;
            listo <= 0;
        end
    end
end

// Saturación en 2^W-1
parameter MAX = (1 << W) - 1;

endmodule
