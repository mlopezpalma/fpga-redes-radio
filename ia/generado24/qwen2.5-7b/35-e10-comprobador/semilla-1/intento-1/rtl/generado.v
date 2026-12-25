module comprueba_fcs
    import common_pkg::*;
(
    input clk,
    input rst,
    input [7:0] rxd,
    input rx_dv,
    output reg fin_bueno
);

reg [31:0] crc_reg;
reg [31:0] fcs_ref = 32'hDEBB20E3;
reg [8*4-1:0] data_reg;
reg [7:0] byte_cnt;
reg [3:0] bit_cnt;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        crc_reg <= 32'hFFFF_FFFF;
        byte_cnt <= 0;
        bit_cnt <= 0;
        data_reg <= 0;
        fin_bueno <= 0;
    end else begin
        if (rx_dv) begin
            case (byte_cnt)
                0: begin
                    // Preámbulo y SFD
                    if (rxd == 8'hD5) byte_cnt <= 1;
                end
                1: begin
                    data_reg[7*4-1:6*4] <= rxd;
                    bit_cnt <= 8;
                end
                2: begin
                    data_reg[6*4-1:5*4] <= rxd;
                    bit_cnt <= 8;
                end
                3: begin
                    data_reg[5*4-1:4*4] <= rxd;
                    bit_cnt <= 8;
                end
                4: begin
                    data_reg[4*4-1:3*4] <= rxd;
                    bit_cnt <= 8;
                end
                5: begin
                    data_reg[3*4-1:2*4] <= rxd;
                    bit_cnt <= 8;
                end
                6: begin
                    data_reg[2*4-1:1*4] <= rxd;
                    bit_cnt <= 8;
                end
                7: begin
                    data_reg[1*4-1:0*4] <= rxd;
                    bit_cnt <= 8;
                    byte_cnt <= 8; // Inicia el CRC
                end
                default: begin
                    if (bit_cnt > 0) begin
                        crc_reg <= update_crc(crc_reg, data_reg[byte_cnt-1][7-bit_cnt+4:bit_cnt+3]);
                        bit_cnt <= bit_cnt - 1;
                    end else if (byte_cnt < 8) begin
                        byte_cnt <= byte_cnt + 1; // Procesa el siguiente byte
                        data_reg <= {data_reg[6*4-1:0], rxd};
                    end else if (byte_cnt == 8) begin
                        crc_reg <= update_crc(crc_reg, fcs_ref);
                        fin_bueno <= (crc_reg == 32'h0); // Comprueba el FCS
                    end
                end
            endcase
        end
    end
end

function [31:0] update_crc;
    input [31:0] crc_in, data_in;
    reg [31:0] crc_out = 32'hFFFF_FFFF;

    always @(crc_in, data_in) begin
        for (int i = 0; i < 8; i = i + 1) begin
            if ((data_in >> i & 1) == 1) begin
                crc_out = polynomial_add(crc_out, crc_polynomial);
            end
        end
    end

    assign update_crc = crc_out;
endfunction

function [31:0] polynomial_add;
    input [31:0] a, b;
    reg [31:0] result;

    always @(a, b) begin
        for (int i = 0; i < 8; i = i + 1) begin
            if ((b >> i & 1) == 1) begin
                result = a ^ crc_polynomial;
            end else begin
                result = a;
            end
        end
    end

    assign polynomial_add = result;
endfunction

// Polinomio CRC-32 de Ethernet
parameter [31:0] crc_polynomial = 32'hEDB88320;

endmodule
