module contador64_avalon (
    input wire clk,
    input wire rst,
    input wire [1:0] avs_address,
    output reg [31:0] avs_readdata,
    input wire avs_write,
    input wire [31:0] avs_writedata,
    output reg avs_waitrequest
);

// Internal signals
reg [63:0] cont;
reg [31:0] cont_lo, cont_hi, sombra_lo, sombra_hi;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        cont <= 64'b0;
        avs_waitrequest <= 1;
    end else begin
        case (avs_address)
            2'b00: begin // ID
                avs_readdata <= 32'h14E90100;
            end
            2'b01: begin // CTRL
                if (avs_write) cont[0] <= avs_writedata[0];
                if (cont[1]) cont <= 64'b0;
            end
            2'b10: begin // CONT_LO
                if (!avs_write) cont_lo <= cont[31:0];
                sombra_hi <= cont[63:32];
            end
            2'b11: begin // CONT_HI
                if (avs_write) cont_hi <= avs_writedata;
                cont[63:32] <= sombra_hi;
            end
        endcase
        if (!cont[0]) begin
            cont <= cont + 1;
            sombra_lo <= cont[31:0];
            sombra_hi <= cont[63:32];
        end
    end
end

always @(posedge clk) begin
    case (avs_address)
        2'b00: avs_readdata <= 32'h14E90100;
        2'b01: if (!avs_write) avs_readdata <= cont_lo;
        2'b10: if (!avs_write) avs_readdata <= cont[31:0];
        2'b11: if (avs_write) avs_readdata <= cont_hi;
    endcase
end

assign avs_waitrequest = (avs_address != 2'b00) && !avs_write;

endmodule
