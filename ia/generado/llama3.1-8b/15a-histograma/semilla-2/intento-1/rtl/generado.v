module histograma(
    input clk,
    input rst,  // síncrono, activo alto
    input val,
    input [B-1:0] dato,
    input lee,
    input [B-1:0] dir,
    output reg cuenta[W-1:0],
    output reg val_cuenta,
    output reg listo
);

// memoria BRAM (lectura síncrona, un puerto de lectura y otro de escritura)
wire [W-1:0] mem [2**B-1:0];

always @(posedge clk) begin
    if (rst) begin
        // borrado las 2^B casillas en N ciclos
        for (int i = 0; i < 2**B; i++) begin
            mem[i] <= 0;
        end
        listo <= 1'b0;
    end else if (val) begin
        // suma 1 a la casilla dato con saturación en 2^W-1
        int aw = dir[B-1];
        int wd = mem[aw][W-1:0] + 1;
        if (wd > (1 << W)-1) wd = (1 << W)-1;
        mem[aw] <= {wd, mem[aw][W-2:0]};
    end else if (lee && !val) begin
        // da la cuenta de dir dos ciclos después con val_cuenta
        int ra = dir[B-1];
        int q = mem[ra][W-1:0];
        if (q == 0 || q == (1 << W)-1) val_cuenta <= q;
        else begin
            // registro de anticipación para cuando la muestra siguiente cae en la casilla que se está escribiendo
            int a1 = ra, v1 = 1'b1, r1 = 1'b0;
            if (a1 == aw) begin
                v1 <= 1'b0; // ya se ha escrito
                r1 <= 1'b1; // ya se ha leído
            end else begin
                a1 <= ra; // registro de anticipación para la próxima escritura
                v1 <= 1'b0;
                r1 <= 1'b0;
            end
        end
    end
end

// sincronización para el conteo y los registros de anticipación
reg [W-1:0] q, a1, wd;
reg fwd, we, wa, vw, nw;
reg v1, r1;

always @(posedge clk) begin
    if (rst) begin
        // borrado las 2^B casillas en N ciclos
        for (int i = 0; i < 2**B; i++) begin
            mem[i] <= 0;
        end
        listo <= 1'b0;
        wd <= 0;
    end else if (!rst && val) begin
        // suma 1 a la casilla dato con saturación en 2^W-1
        wa = dir[B-1];
        wd = mem[wa][W-1:0] + 1;
        if (wd > (1 << W)-1) wd = (1 << W)-1;
    end else if (!rst && lee && !val) begin
        // da la cuenta de dir dos ciclos después con val_cuenta
        ra = dir[B-1];
        q <= mem[ra][W-1:0];
        a1 <= ra; // registro de anticipación para la próxima escritura
        v1 <= 0;
        r1 <= 0;
    end else if (!rst && !val) begin
        // sincronización para el conteo y los registros de anticipación
        fwd = (vw == 1'b1 && aw == a1);
        viejo = q;
        nuevo = None;
        if (fwd) nuevo = wd;
        else if (viejo != 0 && viejo != ((1 << W)-1)) begin
            nuevo = viejo + 1;
        end
        we = (s_borrando == 1'b1) || (v1 == 1'b1);
        wa <= s_ptr if (s_borrando == 1'b1) else a1;
        wd <= 0 if (s_borrando == 1'b1) else nuevo;
        ra <= dato if (!val) else dir[B-1];
    end
end

// registros de anticipación y conteo
reg [W-1:0] s_a1, s_v1, s_r1;
reg s_aw, s_nw, s_vw;
reg s_borrando, s_ptr;

always @(posedge clk) begin
    if (rst) begin
        // borrado las 2^B casillas en N ciclos
        for (int i = 0; i < 2**B; i++) begin
            mem[i] <= 0;
        end
        listo <= 1'b0;
        s_a1 <= 0;
        s_v1 <= 0;
        s_r1 <= 0;
        s_aw <= 0;
        s_nw <= 0;
        s_vw <= 0;
        s_borrando <= 1'b1;
        s_ptr <= 0;
    end else if (!rst) begin
        // sincronización para el conteo y los registros de anticipación
        s_a1 <= a1;
        s_v1 <= v1;
        s_r1 <= r1;
        s_aw <= wa;
        s_nw <= wd;
        s_vw <= we;
        if (s_borrando == 1'b1) begin
            s_ptr <= (s_ptr + 1)'(2**B-1);
            if (s_ptr == (1 << B)-1) begin
                s_borrando <= 1'b0;
                listo <= 1'b1;
            end
        end else if (val) begin
            s_a1 <= ra;
            s_vw <= 1'b1;
        end else if (lee && !val) begin
            s_r1 <= 1'b1;
        end
    end
end

// conteo y salida
assign cuenta = mem[s_ptr][W-1:0];
assign val_cuenta = r1;
assign listo = s_borrando == 1'b0;

endmodule
