module histograma #(
    parameter B=10, W=18
) (
    input wire clk,
    input wire rst,
    input wire val,
    input wire [B-1:0] dato,
    input wire lee,
    input wire [B-1:0] dir,
    output reg [W-1:0] cuenta,
    output reg val_cuenta,
    output reg listo
);

reg [B-1:0] ptr;
reg borrando;
reg [B-1:0] a1, v1, r1;
reg [B-1:0] a2, v2, r2;
reg [W-1:0] c2, aw, nw, vw;
reg [W-1:0] mem [2**B-1:0];
reg q;

always @(posedge clk) begin
    if (rst) begin
        borrando <= 1'b1;
        ptr <= 0;
        listo <= 0;
        v1 <= 0;
        r1 <= 0;
        v2 <= 0;
        r2 <= 0;
        vw <= 0;
        val_cuenta <= 0;
        c2 <= 0;
        aw <= 0;
        nw <= 0;
    end else if (borrando) begin
        ptr <= ptr + 1;
        if (ptr == 2**B - 1) begin
            borrando <= 0;
            listo <= 1;
            val_cuenta <= 0;
            c2 <= 0;
        end
    end else if (val) begin
        a1 <= dato;
        v1 <= 1;
        r1 <= 0;
        c2 <= mem[a1];
        aw <= a1;
        nw <= c2 + 1;
        vw <= 1;
    end else if (lee && !val) begin
        a2 <= dir;
        v2 <= 0;
        r2 <= 1;
        q <= mem[dir];
        c2 <= mem[a1];
        aw <= a1;
        nw <= mem[a1];
        vw <= 0;
    end else if (vw == 1 && aw == a1) begin
        mem[aw] <= nw;
    end else if (v2 == 1 && a2 == a1) begin
        c2 <= q;
    end
end

always @(posedge clk, negedge rst) begin
    if (!rst) begin
        cuenta <= 0;
        listo <= 0;
    end else if (borrando || vw == 1 && aw == a1) begin
        if (nw > 2**W - 1) begin
            c2 <= 2**W - 1;
        end else begin
            c2 <= nw;
        end
        val_cuenta <= 1;
        listo <= 0; // Aseguramos que listo se asigne correctamente
    end else begin
        c2 <= mem[a1];
        val_cuenta <= 0;
        if (borrando) begin
            listo <= 0;
        end
    end
end

assign listo = borrando || (vw == 1 && aw == a1);

endmodule
