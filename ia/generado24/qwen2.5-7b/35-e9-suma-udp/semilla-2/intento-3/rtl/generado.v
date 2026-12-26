module udp_tx_suma #(
    parameter LONG = 8,
    parameter AW = 16,
    parameter REG_RAM = 4096,
    parameter MAC_DST = 6,
    parameter MAC_SRC = 6,
    parameter IP_SRC = 4,
    parameter IP_DST = 4,
    parameter PUERTO_SRC = 2,
    parameter PUERTO_DST = 2,
    parameter TTL = 1
) (
    input wire clk,
    input wire rst,
    input wire escribe,
    input wire [AW-1:0] dir,
    input wire [8*LONG-1:0] dato,
    output reg envia,
    output reg ocupado,
    output reg [8*LONG-1:0] txd,
    output reg tx_en
);

    typedef struct packed {
        logic [15:0] src_port;
        logic [15:0] dst_port;
        logic [31:0] src_ip;
        logic [31:0] dst_ip;
        logic [7:0] length;
        logic [7:0] checksum;
    } udp_header_t;

    typedef struct packed {
        logic [31:0] data[REG_RAM-1:0];
    } udp_data_t;

    // Initialize header fields with static values (as an example)
    udp_header_t header = '{src_port : {PUERTO_SRC{1'b0}},
                            dst_port : {PUERTO_DST{1'b0}},
                            src_ip   : {IP_SRC{1'b0}},
                            dst_ip   : {IP_DST{1'b0}},
                            length  : 8'h0,
                            checksum: 8'h0};

    udp_data_t data;

    reg [15:0] sum = 0;
    reg [15:0] constant_sum = 4294967295; // 0xFFFF in decimal

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            envia <= 0;
            ocupado <= 0;
            txd <= 8*LONG'(4294967295); // Initial value for tx
            sum <= 0;
            tx_en <= 0;
            data.data = '{default : 8*LONG'(0)};
        end else begin
            if (escribe) begin
                data.data[dir] = dato[7:0];
                sum += dato[7:0]; // Accumulate the sum of the data
            end

            if (~ocupado && escribe == 16'd0) begin
                header.length = {8{1'b0}};
                sum += constant_sum; // Combine with the constant sum
                txd <= {{8{1'b0}}, header.src_port, header.dst_port, header.src_ip, header.dst_ip, {8{1'b0}}, sum};
                envia <= 1;
                ocupado <= 1;
                tx_en <= 1;
            end else if (ocupado && escribe == 16'd1) begin
                txd <= {{8{1'b0}}, header.src_port, header.dst_port, header.src_ip, header.dst_ip, {8{1'b0}}, sum};
                envia <= 1;
                tx_en <= 1;
            end else if (ocupado && escribe == 16'd2) begin
                txd <= {{16{1'b1}}}; // Transmite 0xFFFF if sum is 0x0000
                envia <= 1;
                tx_en <= 1;
            end else begin
                envia <= 0;
                ocupado <= 0;
                tx_en <= 0;
            end
        end
    end

endmodule
