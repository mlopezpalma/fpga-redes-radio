module divisor_dos_bits #(parameter W=32) (
    input wire clk,
    input wire rst,
    input wire [avs_address_width-1:0] avs_address,
    input wire avs_read,
    input wire avs_write,
    input wire [avs_writedata_width-1:0] avs_writedata,
    output reg [avs_readdata_width-1:0] avs_readdata,
    output reg ocupado
);
localparam W2 = W/2;
reg [W-1:0] dividendo, divisor, cociente, resto;
reg [W2-1:0] cuenta;

initial begin
    dividendo = {W{1'b0}};
    divisor = {W{1'b0}};
    cociente = {W{1'b0}};
    resto = {W{1'b0}};
    cuenta = W2;
end

always @(posedge clk) begin
    if (rst) begin
        dividendo <= 0;
        divisor <= 0;
        cociente <= 0;
        resto <= 0;
        cuenta <= W2;
        ocupado <= 1'b0;
    end else if (ocupado && (avs_address == 2 || avs_address == 3)) begin
        case (avs_write)
            1'b1: begin
                if (avs_address == 2) dividendo <= {dividendo[W-2:0], avs_writedata[7:0]};
                else if (avs_address == 3) divisor <= {divisor[W-2:0], avs_writedata[7:0]};
            end
        endcase
        cociente <= dividendo;
        resto <= 0;
        ocupado <= 1'b1;
    end else if (ocupado && (avs_address == 4 || avs_address == 5)) begin
        case (avs_read)
            1'b1: begin
                case (avs_address)
                    4: avs_readdata <= cociente >> W2;
                    5: avs_readdata <= resto;
                endcase
            end
        endcase
    end else if (!ocupado && cuenta) begin
        resto <= {resto[W-1:W2], (cociente >> (W - 1)) & 1};
        cociente <= {cociente[W-1:W2], (resto >> W2) >= divisor} & {W{1'b1}};
        if (!cuenta) ocupado <= 1'b0;
        else cuenta <= cuenta - 1;
    end
end

endmodule
