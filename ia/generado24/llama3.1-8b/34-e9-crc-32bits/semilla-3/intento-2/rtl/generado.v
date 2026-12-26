module crc32_d32(
    input  wire clk,
    input  wire rst,
    input  wire inicio,
    input  [31:0] dato,
    output reg [31:0] crc,
    output reg residuo_ok
);

reg [7:0] byte;
wire [31:0] CRCcrc;

always @(posedge clk)
begin
    if (rst)
        begin
            crc <= 32'd0;
            byte <= 8'd0;
            residuo_ok <= 1'b0;
        end
    else if (inicio)
        begin
            crc <= 32'd0;
            byte <= dato[31:24];
            dato_val <= dato[23:16];
        end
    else
        begin
            CRCcrc = {CRCcrc,byte};
            CRCcrc = CRCcrc ^ 32'h04C11DB7;
            if (CRCcrc == 32'd0)
                residuo_ok <= 1'b1;
        end
end

module crc_paralelo(
    input  wire clk,
    input  wire rst,
    input  [7:0] din,
    output reg [31:0] crc
);

reg [3:0] estado;

always @(posedge clk)
begin
    if (rst)
        begin
            crc <= {32{1'b0}};
            estado <= 4'd0;
        end
    else
        begin
            case (estado)
                4'h0:
                    begin
                        crc[31:24] <= din;
                        crc[23:16] <= din[7:0];
                        crc[15:8]  <= din[6:0];
                        crc[7:0]   <= din[5:0];
                        estado <= 4'h1;
                    end
                4'h1:
                    begin
                        crc[31:24] <= crc[31:24] ^ din;
                        crc[23:16] <= crc[23:16] ^ din[7:0];
                        crc[15:8]  <= crc[15:8]  ^ din[6:0];
                        crc[7:0]   <= crc[7:0]   ^ din[5:0];
                        estado <= 4'h2;
                    end
                4'h2:
                    begin
                        crc[31:24] <= crc[31:24] ^ crc[23:16];
                        crc[23:16] <= crc[23:16] ^ crc[15:8];
                        crc[15:8]  <= crc[15:8]  ^ crc[7:0];
                        estado <= 4'h3;
                    end
                4'h3:
                    begin
                        crc[31:24] <= crc[31:24] ^ crc[23:16];
                        crc[23:16] <= crc[23:16] ^ crc[15:8];
                        crc[15:8]  <= crc[15:8]  ^ crc[7:0];
                        estado <= 4'h0;
                    end
            endcase
        end
end

endmodule
