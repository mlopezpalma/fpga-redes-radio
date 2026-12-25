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

parameter B = 10;
parameter W = 18;

reg [W-1:0] valor;
reg [B-1:0] ptr;
reg [B-1:0] borrando;
reg [B-1:0] q;
reg v1, r1;
reg we, wa, wd;

always @(posedge clk) begin
    if (rst)
        begin
            borrando <= 1;
            ptr <= 0;
            listo <= 0;
            valor <= 0;
            val_cuenta <= 0;
            q <= 0;
            v1 <= 0;
            r1 <= 0;
            we <= 0;
            wa <= 0;
            wd <= 0;
        end
    else if (borrando == 1)
        begin
            ptr <= (ptr + 1) % ((1 << B) - 1);
            if (ptr == (1 << B) - 1)
                borrando <= 0;
        end
    else
        begin
            valor <= val ? dato : dir;
            v1 <= val && listo;
            r1 <= lee && !val && listo;
            we <= borrando || v1 || r1;
            wa <= ptr;
            wd <= (we) ? valor : q;
        end

    if (we)
        begin
            q <= 0;
            cuenta <= wd;
            val_cuenta <= r1;
        end
    else
        begin
            cuenta <= valor;
            val_cuenta <= v1;
        end

    listo <= borrando == 1;

end

always @(posedge clk) begin
    if (val && !listo)
        q <= dato;
end

endmodule
