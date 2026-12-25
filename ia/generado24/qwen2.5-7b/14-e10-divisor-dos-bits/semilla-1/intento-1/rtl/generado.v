module divisor_dos_bits #(
    parameter W = 32
) (
    input clk,
    input rst,
    input [W-1:0] avs_address,
    output reg avs_waitrequest,
    input avs_read,
    input avs_write,
    input [W-1:0] avs_writedata,
    input [7:0] avs_byteenable,
    output [W-1:0] avs_readdata
);

reg [W-1:0] dividendo, divisor, cociente, resto;
reg ocupado, por_cero;
integer cuenta;

initial begin
    dividendo = 0;
    divisor = 0;
    cociente = 2**W - 1;
    resto = 0;
    ocupado = 0;
    por_cero = 0;
    cuenta = W / 2;
end

always @(posedge clk) begin
    if (rst) begin
        dividendo <= 0;
        divisor <= 0;
        cociente <= 2**W - 1;
        resto <= 0;
        ocupado <= 0;
        por_cero <= 0;
        cuenta <= W / 2;
    end else begin
        if (ocupado) begin
            rest <= (rest << 1) | (cociente >> (W - 1) & 1);
            cabe <= rest >= divisor;
            resto <= (rest - divisor * cabe) & (2**W - 1);
            cociente <= ((cociente << 1) | cabe) & (2**W - 1);
            if (--cuenta == 0) ocupado <= 0;
        end else if (avs_write && avs_address == 3) begin
            divisor <= (divisor & ~{8{avs_byteenable[7:6]}} | {8{avs_writedata[W-1:W-8]}} & {8{avs_byteenable[7:6]}}) & (2**W - 1);
            cociente <= 2**W - 1;
            resto <= dividendo;
            ocupado <= 1;
            por_cero <= divisor == 0;
        end
    end
end

always @(*) begin
    avs_waitrequest = ocupado && (avs_address inside {2,3,4,5}) && (avs_read || avs_write);
end

always @(posedge clk) begin
    if (!rst) begin
        avs_readdata <= 0;
    end else if (ocupado) begin
        case (avs_address)
            0: avs_readdata <= 16'h14A0_0100;
            1: avs_readdata <= {por_cero, ocupado};
            2: avs_readdata <= dividendo;
            3: avs_readdata <= divisor;
            4: avs_readdata <= cociente;
            5: avs_readdata <= resto;
        endcase
    end else if (avs_read) begin
        case (avs_address)
            0: avs_readdata <= 16'h14A0_0100;
            1: avs_readdata <= {por_cero, ocupado};
            2: avs_readdata <= dividendo;
            3: avs_readdata <= divisor;
            4: avs_readdata <= cociente;
            5: avs_readdata <= resto;
        endcase
    end
end

endmodule
