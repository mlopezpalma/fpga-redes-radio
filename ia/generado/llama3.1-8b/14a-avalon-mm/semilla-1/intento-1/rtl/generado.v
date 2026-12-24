module divisor_avalon (
    input clk,
    input rst,
    output [2:0] avs_address,
    output avs_read,
    output avs_write,
    output [31:0] avs_writedata,
    output [3:0] avs_byteenable,
    input [31:0] avs_waitrequest,
    input [31:0] avs_readdata
);

parameter W = 32;

reg [W-1:0] dividendo, divisor;
reg [W-1:0] q, r;
reg [2:0] estado;
reg ocupado, por_cero;
wire waitrequest_combinacional;

always_comb begin
    if (ocupado) begin
        rr = {r<<1, q[W-1]};
        cabe = rr >= divisor;
        r = (rr - divisor) & ((1 << W)-1);
        q = (q<<1 | cabe) & ((1 << W)-1);
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        dividendo <= 0;
        divisor <= 0;
        q <= 0;
        r <= 0;
        estado <= 0;
        ocupado <= 0;
        por_cero <= 0;
    end else begin
        waitrequest_combinacional = (ocupado && (avs_address == 2 || avs_address == 3 || avs_address == 4 || avs_address == 5));
        if (avs_write) begin
            if (avs_address == 2) begin
                dividendo <= {dividendo & ~(mascara_bytes(avs_byteenable)) | avs_writedata & mascara_bytes(avs_byteenable)};
            end else if (avs_address == 3) begin
                divisor <= {divisor & ~(mascara_bytes(avs_byteenable)) | avs_writedata & mascara_bytes(avs_byteenable)};
                q <= dividendo;
                r <= 0;
                ocupado <= W;
                por_cero <= divisor == 0;
            end
        end else if (avs_read) begin
            case (avs_address)
                2: avs_readdata <= dividendo;
                3: avs_readdata <= divisor;
                4: avs_readdata <= q;
                5: avs_readdata <= r;
                default: avs_readdata <= 0;
            endcase
        end
    end
end

always_comb begin
    estado = {por_cero, ocupado};
end

reg [W-1:0] m;

assign m = (mascara_bytes(avs_byteenable) & ((1 << W)-1));

endmodule
