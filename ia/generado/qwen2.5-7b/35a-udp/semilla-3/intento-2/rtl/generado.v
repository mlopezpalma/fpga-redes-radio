module udp_tx #(
    parameter LONG = 64,
    parameter MAC_DST = 16'hFFFF_FFFF_FFFF,
    parameter MAC_SRC = 16'h02_00_00_00_00_30,
    parameter IP_SRC = 32'hC0A8_0A1E,
    parameter IP_DST = 32'hC0A8_0A01,
    parameter PUERTO_SRC = 16'h7D28,
    parameter PUERTO_DST = 16'h7D29,
    parameter TTL = 8'b0100_0000
) (
    input wire clk,
    input wire rst,
    output reg [7:0] txd,
    output reg tx_en,
    input wire escribe,
    input wire envia,
    input wire [3:0] dir,
    input wire [7:0] dato
);
    localparam HUECO = 12;
    localparam LATENCIA = 2;

    reg [31:0] ident;
    reg [63:0] crc_reg;
    reg [7:0] ram [0:LONG-1];
    integer k;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            tx_en <= 0;
            txd <= 8'h55;
            for (k = 0; k < 7; k = k + 1)
                ram[k] <= 8'h55;
            ident <= 32'h0000_0000;
        end else begin
            if (escribe) begin
                ram[dir] <= dato;
            end

            if (envia && (tx_en == 0)) begin
                tx_en <= 1;
                txd <= 8'b0101_0101; // Preamble
                ident <= ident + 1;
            end else if (tx_en) begin
                k = k + 1;
                case (k)
                    0: begin
                        txd <= 8'h0101_0101; // Preamble continued
                        tx_en <= 0;
                    end
                    1: begin
                        txd <= 8'hD5;
                        tx_en <= 0;
                    end
                    2: begin
                        txd <= 8'h55;
                        tx_en <= 0;
                    end
                    3: begin
                        txd <= 8'h55;
                        tx_en <= 1;
                    end
                    4: begin
                        txd <= 8'hD5;
                        tx_en <= 1;
                    end
                    5: begin
                        txd <= ram[0];
                        tx_en <= 1;
                    end
                    // IPv4 header (without options)
                    6: begin
                        txd <= 8'h45; // Version, IHL (20 bytes)
                        tx_en <= 1;
                    end
                    7: begin
                        txd <= 8'h31; // Total Length
                        tx_en <= 1;
                    end
                    8: begin
                        txd <= {TTL, 8'b0000_0000}; // Time to Live
                        tx_en <= 1;
                    end
                    9: begin
                        txd <= 8'h11; // Protocol (UDP)
                        tx_en <= 1;
                    end
                    10: begin
                        txd <= ident[31:24]; // Identification
                        tx_en <= 1;
                    end
                    11: begin
                        txd <= ident[23:16]; // Identification (continued)
                        tx_en <= 1;
                    end
                    12: begin
                        txd <= ident[15:8]; // Identification (continued)
                        tx_en <= 1;
                    end
                    13: begin
                        txd <= {TTL, 8'b0000_0000}; // Flags, Fragment offset
                        tx_en <= 1;
                    end
                    14: begin
                        txd <= ram[1]; // Source IP address
                        tx_en <= 1;
                    end
                    15: begin
                        txd <= ram[2]; // Source IP address (continued)
                        tx_en <= 1;
                    end
                    16: begin
                        txd <= ram[3]; // Destination IP address
                        tx_en <= 1;
                    end
                    17: begin
                        txd <= ram[4]; // Destination IP address (continued)
                        tx_en <= 1;
                    end
                    18: begin
                        txd <= {PUERTO_SRC, PUERTO_DST}; // Source and destination port numbers
                        tx_en <= 1;
                    end
                    19: begin
                        txd <= ram[5]; // UDP checksum (zero)
                        tx_en <= 0;
                    end
                    // UDP data
                    20 to 79: begin
                        txd <= ram[k-20];
                        tx_en <= 1;
                    end
                    80: begin
                        crc_reg[31:0] <= ~crc_reg[31:0]; // Complement the CRC value
                        txd <= {crc_reg[31], crc_reg[24], crc_reg[16], crc_reg[8], crc_reg[0]};
                        tx_en <= 0;
                    end
                endcase
            end else if (tx_en == 0) begin
                for (k = 0; k < HUECO; k = k + 1) begin
                    txd <= 8'hFF;
                    #LATENCIA;
                end
                tx_en <= 1;
            end else begin
                txd <= 8'h55;
                tx_en <= 0;
            end
        end
    end
endmodule

localparam PREAMBULO = 8'b0101_0101_0101_0101_0101_0101_0101_0101_0101_0101_0101_0101_0101_0101_0101;
