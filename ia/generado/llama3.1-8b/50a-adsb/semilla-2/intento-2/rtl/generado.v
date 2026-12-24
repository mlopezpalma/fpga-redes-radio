module adsb_rx #(parameter W = 12, parameter K = 4) (
    input clk,
    input rst,
    input val_in,
    input [W-1:0] i_in,
    input [W-1:0] q_in,
    output reg mag,
    output reg det,
    output reg datos,
    output reg mitad,
    output reg bit_ppm,
    output reg nbit,
    output reg msg_val,
    output [7:0] dato,
    output [23:0] msg,
    output [1:0] largo,
    output [5:0] sindrome
);

reg [W-1:0] ventana[15:0];
reg [W-1:0] i, q;
reg umbral;
reg p0, p1, p2, p3, p6, p7, p8, p9;
reg forma;
reg paridad;

wire [23:0] crc_bits;
wire [5:0] crc_sindrome;

always @(posedge clk) begin
    if (rst) begin
        mag <= 1'b0;
        det <= 1'b0;
        datos <= 1'b0;
        mitad <= 1'b0;
        bit_ppm <= 1'b0;
        msg_val <= 1'b0;
        crc_bits <= 24'b0;
    end else begin
        ventana[15] <= mag;
        for (int i = 14; i >= 0; i--) begin
            ventana[i] <= ventana[i+1];
        end

        p0 <= ventana[PULSOS[0]];
        p1 <= ventana[PULSOS[1]];
        p2 <= ventana[PULSOS[2]];
        p3 <= ventana[PULSOS[3]];
        p6 <= ventana[SILENCIO[5]];
        p7 <= ventana[SILENCIO[6]];
        p8 <= ventana[SILENCIO[7]];
        p9 <= ventana[SILENCIO[8]];

        umbral <= (p0 + p1 + p2 + p3) > UMBRAL;
        forma <= (p0 > p1) & (p2 > p1) & (p2 > p3) & (p6 < p7) & (p7 > p8) & (p9 < p8);

        mag <= ventana[15];
    end
end

always @(posedge clk) begin
    if (rst || !umbral || !forma) crc_bits <= 24'b0;
    else begin
        crc_bits <= {1'b0, crc_bits[W-2:0]};
    end
end

function [23:0] paso_crc(input [23:0] s, input [W-1:0] b);
begin
    fb = (s[W-2] ^ b) & 1;
    return {s << 1, POLY if fb else 0};
end

always @(posedge clk) begin
    if (rst || !umbral || !forma) paridad <= 1'b0;
    else begin
        paridad <= paso_crc(crc_bits[W-2:0], i_in);
    end
end

function [5:0] paridad_calc(input [63:0] bits);
begin
    s = 0;
    for (int i = 0; i < 24; i++) begin
        s = paso_crc(s, bits[i]);
    end
    return {s >> 18, s >> 17, s >> 16, s >> 15, s >> 14, s >> 13};
end

always @(posedge clk) begin
    if (rst || !umbral || !forma) crc_sindrome <= 6'b0;
    else begin
        crc_sindrome <= paridad_calc({crc_bits[23:20], i_in});
    end
end

always @(posedge clk) begin
    if (rst) msg_val <= 1'b0;
    else if (umbral && forma) begin
        msg_val <= 1'b1;
    end else if (!msg_val && umbral && forma) begin
        msg_val <= 1'b1;
    end
end

always @(posedge clk) begin
    if (rst) datos <= 1'b0;
    else if (umbral && forma) begin
        datos <= 1'b1;
    end
end

always @(posedge clk) begin
    if (rst) mitad <= 1'b0;
    else if (datos) begin
        if (!mitad) begin
            mitad <= 1'b1;
            bit_ppm <= i_in > q_in;
        end else begin
            nbit <= 1'b1;
            dato <= {i_in, q_in};
            msg <= {msg << 8, dato};
            largo <= (nbit ? 2 : 1);
            sindrome <= crc_sindrome;
            datos <= 1'b0;
        end
    end
end

endmodule
