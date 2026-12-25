module divisor_dos_bits #(parameter W=32) (
    input wire clk,
    input wire rst,
    input wire [avs_address_width-1:0] avs_address,
    input wire avs_read,
    input wire avs_write,
    input wire [W-1:0] avs_writedata,
    input wire [7:0] avs_byteenable,
    output reg avs_waitrequest,
    output reg [W-1:0] avs_readdata
);

localparam ID = 4295836800; // 0x14A0_0100

reg [W-1:0] dividendo, divisor;
reg [W-1:0] q, r;
reg ocupado, por_cero;
reg [W/2-1:0] cuenta;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        dividendo <= 0;
        divisor <= 0;
        q <= 0;
        r <= 0;
        ocupado <= 0;
        por_cero <= 0;
        cuenta <= W/2;
    end else if (ocupado) begin
        reg [W-1:0] rr;
        rr = {r, r[31:W]} | {(q >> (W-1)) & 1};
        if (rr >= divisor) begin
            r <= rr - divisor;
        end else begin
            r <= rr;
        end
        q <= {2{q[W-1:W-2]}, (q >> W)} | (r >> W);
        cuenta <= cuenta - 1;
        ocupado <= (cuenta != 0);
    end else if (avs_write) begin
        case (avs_address)
            2: dividendo <= {dividendo[30:0], avs_writedata[7:0]} & {(8{~avs_byteenable[0]) | 16'hFFFF};
            3: divisor <= {divisor[30:0], avs_writedata[7:0]} & {(8{~avs_byteenable[0]) | 16'hFFFF};
        endcase
        q <= 0;
        r <= dividendo;
        ocupado <= (divisor != 0);
        por_cero <= (divisor == 0);
        cuenta <= W/2;
    end
end

assign avs_waitrequest = ocupado && ~avs_read;

always @(posedge clk) begin
    case (avs_address)
        0: avs_readdata <= ID;
        1: avs_readdata <= {por_cero, ocupado};
        2: avs_readdata <= dividendo;
        3: avs_readdata <= divisor;
        4: avs_readdata <= q;
        5: avs_readdata <= r;
    endcase
end

endmodule
