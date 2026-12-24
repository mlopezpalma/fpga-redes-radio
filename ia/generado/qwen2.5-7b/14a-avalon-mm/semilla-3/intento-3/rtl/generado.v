module divisor_avalon #(parameter W=32) (
    input wire clk,
    input wire rst,
    input wire avs_address,
    input wire avs_read,
    output reg avs_waitrequest,
    input wire avs_write,
    input wire [W-1:0] avs_writedata,
    input wire [7:0] avs_byteenable,
    output reg [W-1:0] avs_readdata
);

reg [31:0] dividendo;
reg [31:0] divisor;
reg [W-1:0] cociente;
reg [W-1:0] resto;
reg por_cero;
reg ocupado;
reg [7:0] byteenable;
reg [31:0] estado;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        dividendo <= 32'b0;
        divisor <= 32'b0;
        cociente <= 32'b0;
        resto <= 32'b0;
        por_cero <= 1'b0;
        ocupado <= 1'b0;
        estado <= 8'h00;
    end else begin
        if (avs_write) begin
            case (avs_address)
                4'd2: dividendo[7 * byteenable[0] +: 8] <= avs_writedata[7 * byteenable[0] +: 8];
                4'd3: divisor[7 * byteenable[1] +: 8] <= avs_writedata[7 * byteenable[1] +: 8];
            endcase
        end

        if (ocupado) begin
            resto = {29'b0, (resto << 1) | (cociente >> (W-1))};
            if (resto >= divisor) begin
                resto = resto - divisor;
                cociente = {30'b0, 1'b1} & cociente;
            end else begin
                cociente = {30'b0, 1'b0} | cociente;
            end
            ocupado <= !por_cero && (resto != 0 || cociente != 0);
        end

        if (!ocupado) begin
            case (avs_address)
                4'd2: dividendo[7 * byteenable[0] +: 8] <= avs_writedata[7 * byteenable[0] +: 8];
                4'd3: divisor[7 * byteenable[1] +: 8] <= avs_writedata[7 * byteenable[1] +: 8];
            endcase
        end

        if (avs_address == 4'd0) begin
            estado <= 8'h14A0_01;
        end else if (avs_address == 4'd1) begin
            estado <= {2'b0, por_cero, ocupado};
        end else if (avs_address >= 4'd2 && avs_address <= 4'd5) begin
            case (avs_read)
                1'b1: 
                    if (avs_address == 4'd4) begin
                        avs_readdata <= cociente;
                    end else if (avs_address == 4'd5) begin
                        avs_readdata <= resto;
                    end else if (avs_address >= 4'd2 && avs_address <= 4'd3) begin
                        avs_readdata <= dividendo[7 * byteenable[0] +: 8];
                    end
            endcase
        end
    end
end

assign avs_waitrequest = ocupado && (avs_address >= 4'd2 && avs_address <= 4'd5) && (avs_read || avs_write);

endmodule
