module crc32_d32(
    input  wire clk,
    input  wire rst,
    input  wire inicio,
    input  [31:0] dato,
    output reg [31:0] crc,
    output reg residuo_ok
);

reg [7:0] byte;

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
            crc_paralelo CRC (
                .clk(clk),
                .rst(rst),
                .din(byte),
                .din_val(dato_val),
                .poli(32'h04C11DB7),
                .init(32'hFFFFFFFF),
                .xorout(32'hFFFFFFFF),
                .reflejado(1'b1),
                .residuo(32'hDEBB20E3)
            );
            crc[31:24] <= CRC.crc[31:24];
            crc[23:16] <= CRC.crc[23:16];
            crc[15:8]  <= CRC.crc[15:8];
            crc[7:0]   <= CRC.crc[7:0];
            
            if (CRC.residuo == 32'hDEBB20E3)
                residuo_ok <= 1'b1;
        end
end

module crc_paralelo(
    input  wire clk,
    input  wire rst,
    input  [7:0] din,
    input  [7:0] din_val,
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
                        crc[31:24] <= din_val;
                        crc[23:16] <= din[7:0];
                        crc[15:8]  <= din[6:0];
                        crc[7:0]   <= din[5:0];
                        estado <= 4'h1;
                    end
                4'h1:
                    begin
                        crc[31:24] <= crc[31:24] ^ din_val;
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
