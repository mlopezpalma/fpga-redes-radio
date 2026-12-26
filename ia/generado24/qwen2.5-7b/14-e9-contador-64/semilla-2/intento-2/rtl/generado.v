module contador64_avalon (
    input wire clk,
    input wire rst,
    input wire [1:0] avs_address,
    output reg [31:0] avs_readdata,
    input wire avs_write,
    input wire [31:0] avs_writedata
);
    localparam ID = 32'h14E9_0100;
    reg [63:0] cont, cont_sombra;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cont <= 64'b0;
            cont_sombra <= 64'b0;
            avs_readdata <= ID;
        end else if (avs_write) begin
            case (avs_address)
                2: begin // CONT_LO
                    if (avs_address[1]) cont <= {cont[31:0], cont_sombra};
                    cont_sombra <= avs_writedata[31:0];
                end
                3: begin // CONT_HI
                    if (avs_address[1]) cont_sombra <= {cont[63:32], cont[31:0]};
                end
                default: begin
                    if (avs_address[1] & avs_writedata[0]) cont <= 64'b0;
                end
            endcase
        end else begin
            case (avs_address)
                0: avs_readdata <= ID;
                2: avs_readdata <= cont[31:0];
                3: avs_readdata <= cont[63:32];
                default: avs_readdata <= {cont[63:0], cont_sombra};
            endcase
        end
    end
endmodule
