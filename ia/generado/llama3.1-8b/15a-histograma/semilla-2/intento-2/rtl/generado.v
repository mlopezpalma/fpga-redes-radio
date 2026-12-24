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

reg [W-1:0] q, a1, wd;
reg fwd, we, wa, vw, nw;
reg v1, r1;

reg [W-1:0] s_a1, s_vw, s_nw, s_aw;
reg s_borrando, s_ptr;
reg s_q, s_v1, s_r1;

initial begin
    for (int i = 0; i < 2**B; i++) begin
        mem[i] <= 0;
    end
end

always @(posedge clk) begin
    if (rst) begin
        // borrado las 2^B casillas en N ciclos
        s_borrando <= 1'b1;
        s_ptr <= 0;
        listo <= 1'b0;
    end else if (!rst && val) begin
        // suma 1 a la casilla dato con saturación en 2^W-1
        wa <= dir[B-1];
        wd <= mem[wa][W-1:0] + 1;
        if (wd > ((1 << W)-1)) wd <= (1 << W)-1;
    end else if (!rst && lee && !val) begin
        // da la cuenta de dir dos ciclos después con val_cuenta
        s_q <= mem[dir[B-1]][W-1:0];
        a1 <= dir[B-1]; 
        v1 <= 0;
        r1 <= 0;
    end else if (!rst && !val) begin
        // sincronización para el conteo y los registros de anticipación
        fwd <= (vw == 1'b1 && aw == a1);
        viejo <= s_q;
        nuevo <= None;
        if (fwd) nuevo <= wd;
        else if (viejo != 0 && viejo != ((1 << W)-1)) begin
            nuevo <= viejo + 1;
        end
        we <= (s_borrando == 1'b1) || (v1 == 1'b1);
        wa <= s_ptr if (s_borrando == 1'b1) else a1;
        wd <= 0 if (s_borrando == 1'b1) else nuevo;
    end
end

always @(posedge clk) begin
    if (rst) begin
        // borrado las 2^B casillas en N ciclos
        listo <= 1'b0;
        s_q <= 0;
        v1 <= 0;
        r1 <= 0;
        s_vw <= 0;
        s_nw <= 0;
        s_aw <= 0;
    end else if (!rst && val) begin
        // suma 1 a la casilla dato con saturación en 2^W-1
        s_q <= mem[wa][W-1:0];
        v1 <= 1'b1; 
        r1 <= 0;
    end else if (!rst && lee && !val) begin
        // da la cuenta de dir dos ciclos después con val_cuenta
        r1 <= 1'b1;
    end else if (!rst && !val) begin
        // sincronización para el conteo y los registros de anticipación
        s_vw <= we;
        s_nw <= wd;
        s_aw <= wa;
        if (s_borrando == 1'b1) begin
            s_ptr <= (s_ptr + 1)'(2**B-1);
            if (s_ptr == ((1 << B)-1)) begin
                s_borrando <= 1'b0;
                listo <= 1'b1;
            end
        end else if (val) begin
            v1 <= 1'b1; 
        end else if (lee && !val) begin
            r1 <= 1'b1;
        end
    end
end

// conteo y salida
assign cuenta = mem[s_ptr][W-1:0];
assign val_cuenta = r1;
assign listo = s_borrando == 1'b0;

endmodule
