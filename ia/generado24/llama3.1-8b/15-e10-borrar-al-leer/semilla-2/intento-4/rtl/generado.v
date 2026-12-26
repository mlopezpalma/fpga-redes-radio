module histograma(
    input clk,
    input rst,
    input val,
    input [B-1:0] dato,
    input lee,
    input [B-1:0] dir,
    output reg [W-1:0] cuenta,
    output reg val_cuenta,
    output reg listo
);

reg [W-1:0] q, nw;
reg [B-1:0] aw, a1, ptr;
reg v1, r1, vw, borrando;
reg [B-1:0] mem [0:((1 << B) - 1)];

parameter B = 10;
parameter W = 18;

initial begin
    // Inicializar memoria con ceros
    for (int i = 0; i < (1 << B); i++) begin
        mem[i] = 0;
    end
end

always @(posedge clk) begin
    if (rst) begin
        borrando <= 1'b1;
        ptr <= 0;
        listo <= 0;
        v1 <= 0;
        r1 <= 0;
        vw <= 0;
        val_cuenta <= 0;
        cuenta <= 0;
    end else if (borrando == 1'b1) begin
        // Borrar memoria y avanzar al siguiente registro
        ptr <= (ptr + 1'b1) % ((1 << B) - 1'b1);
        if (ptr == (1 << B) - 1'b1) begin
            borrando <= 0;
            listo <= 1;
        end
    end else begin
        // Actualizar valores de registro
        q <= mem[dir];
        nw <= (q + 1'b1);
        if (nw == ((1 << W) - 1'b1)) nw <= 0;
        aw <= ptr;
        a1 <= dir;
        v1 <= val && listo;
        r1 <= lee && !val && listo;
        vw <= borrando | v1 | r1;
        // Actualizar memoria
        if (borrando == 1'b1 || v1 == 1'b1 || r1 == 1'b1) begin
            mem[aw] <= nw;
        end
        // Actualizar cuenta y valor de cuenta
        if (!rst) begin
            cuenta <= nw;
            val_cuenta <= r1;
        end
    end
end

assign we = borrando | v1 | r1;

always @* begin
    if (val && !lee) begin
        // Escribir en la casilla que se acaba de leer también
        mem[dir] <= 0;
    end
end

endmodule
