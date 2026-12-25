module histogram #(parameter B=10, parameter W=18) (
    input clk,
    input rst,
    input val,
    input [B-1:0] dato,
    output reg [W-1:0] cuenta,
    output reg val_cuenta,
    output listo,
    input lee,
    input [B-1:0] dir
);

    localparam MAX = (1 << W) - 1;
    reg [B-1:0] ptr;
    reg borrando;
    reg [W-1:0] mem [2**B-1:0];
    reg [B-1:0] a1, v1, r1, aw, nw, vw;

    always @(posedge clk) begin
        if (rst) begin
            ptr <= 0;
            borrando <= 1;
            listo <= 0;
            val_cuenta <= 0;
            mem <= '{default: 0};
            a1 <= 0;
            v1 <= 0;
            r1 <= 0;
            aw <= 0;
            nw <= 0;
            vw <= 0;
        end
        else if (borrando) begin
            ptr <= (ptr + 1) % (2**B);
            if (ptr == (2**B - 1)) begin
                borrando <= 0;
                listo <= 1;
            end
        end
        else if (val) begin
            mem[ptr] <= MAX;
            a1 <= dato;
            v1 <= 1;
            r1 <= 0;
            aw <= ptr;
            nw <= MAX;
            vw <= 1;
        end
        else if (lee && listo) begin
            mem[dir] <= 0;
            val_cuenta <= 1;
            aw <= dir;
            nw <= 0;
            vw <= 1;
        end
        else if (v1 || r1) begin
            mem[aw] <= nw;
            a1 <= dato;
            v1 <= 0;
            r1 <= 0;
            aw <= ptr;
            nw <= 0;
            vw <= 0;
        end
        else if (vw == 1 && a1 == aw) begin
            mem[dir] <= mem[dir] + 1;
            val_cuenta <= 1;
            aw <= dir;
            nw <= mem[dir];
            vw <= 0;
        end
    end

    assign cuenta = mem[ptr];

endmodule
