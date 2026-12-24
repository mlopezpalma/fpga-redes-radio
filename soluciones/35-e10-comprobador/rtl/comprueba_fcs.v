// Solución del ejercicio 10 del capítulo 35: comprobador de FCS en
// recepción (GMII). Tras el SFD pasa por el CRC cada byte, FCS incluido; al
// bajar rx_dv, la trama es buena si el registro vale el residuo 0xDEBB20E3.
module comprueba_fcs (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] rxd,
    input  wire       rx_dv,
    output reg        fin,          // pulso al acabar cada trama
    output reg        bueno         // válido con fin
);
    function [31:0] crc8(input [31:0] c, input [7:0] d);
        integer i;
        reg [31:0] r;
        begin
            r = c;
            for (i = 0; i < 8; i = i + 1)
                r = (r[0] ^ d[i]) ? (r >> 1) ^ 32'hEDB8_8320 : r >> 1;
            crc8 = r;
        end
    endfunction

    reg        dentro;              // ya ha pasado el SFD
    reg        dv_ant;
    reg [31:0] crc;
    always @(posedge clk) begin
        fin <= 1'b0;
        dv_ant <= rx_dv;
        if (rst) begin
            dentro <= 1'b0;
            bueno  <= 1'b0;
        end else if (rx_dv) begin
            if (!dentro && rxd == 8'hD5) begin
                dentro <= 1'b1;
                crc    <= 32'hFFFF_FFFF;
            end else if (dentro)
                crc <= crc8(crc, rxd);
        end else if (dv_ant) begin
            fin    <= 1'b1;
            bueno  <= dentro && (crc == 32'hDEBB_20E3);
            dentro <= 1'b0;
        end
    end
endmodule
