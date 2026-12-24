module divisor_avalon (
    input clk,
    input rst,
    output [2:0] avs_address,
    output avs_read,
    output avs_write,
    output [31:0] avs_writedata,
    output [3:0] avs_byteenable,
    output reg [31:0] avs_waitrequest,
    output reg [31:0] avs_readdata
);

parameter W = 32;

reg [W-1:0] dividendo, divisor;
reg [W-1:0] q, r;
reg [2:0] estado;
reg ocupado, por_cero;

wire waitrequest_combinacional;

always @(avs_address or avs_read or avs_write) begin
    if (avs_write && avs_address == 3) begin
        divisor <= {divisor & ~(mascara_bytes(avs_byteenable)) | avs_writedata & mascara_bytes(avs_byteenable)};
        q <= dividendo;
        r <= 0;
        ocupado <= W;
        por_cero <= divisor == 0;
    end else if (avs_read) begin
        case (avs_address)
            2: avs_readdata <= dividendo;
            3: avs_readdata <= divisor;
            4: avs_readdata <= q;
            5: avs_readdata <= r;
            default: avs_readdata <= 0;
        endcase
    end else if (avs_write && avs_address == 2) begin
        dividendo <= {dividendo & ~(mascara_bytes(avs_byteenable)) | avs_writedata & mascara_bytes(avs_byteenable)};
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
        avs_waitrequest <= 0;
    end else begin
        waitrequest_combinacional = (ocupado && (avs_address == 2 || avs_address == 3 || avs_address == 4 || avs_address == 5));
        if (waitrequest_combinacional) begin
            avs_waitrequest <= 1;
        end else begin
            avs_waitrequest <= 0;
        end

        rr = {r<<1, q[W-1]};
        cabe = rr >= divisor;
        r = (rr - divisor) & ((1 << W)-1);
        q = (q<<1 | cabe) & ((1 << W)-1);

        if (avs_write && avs_address == 3) begin
            ocupado <= W;
            por_cero <= divisor == 0;
        end else if (!waitrequest_combinacional && !por_cero) begin
            ocupado <= ocupado - 1;
        end

        if (ocupado) begin
            avs_readdata <= {r<<1, q[W-1]};
        end else begin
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

reg [W-1:0] m;

function reg [31:0] mascara_bytes(input [3:0] be);
begin
    for (i = 0; i < 4; i++) begin
        if (be[i]) begin
            mascara_bytes = {mascara_bytes | (1 << (8 * i))};
        end
    end
end

always @(avs_byteenable or avs_address) begin
    case (avs_address)
        2: m <= {mascara_bytes(avs_byteenable) & ((1 << W)-1)};
        3: m <= {mascara_bytes(avs_byteenable) & ((1 << W)-1)};
        4: m <= {mascara_bytes(avs_byteenable) & ((1 << W)-1)};
        5: m <= {mascara_bytes(avs_byteenable) & ((1 << W)-1)};
        default: m <= 0;
    endcase
end

assign avs_waitrequest = waitrequest_combinacional;

endmodule
