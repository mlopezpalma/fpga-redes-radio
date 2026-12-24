module udp_tx (
    input wire clk,
    input wire rst,
    input wire escribe,
    input wire [5:0] dir,
    input wire [7:0] dato,
    input wire envia,
    output reg ocupado,
    output reg [7:0] txd,
    output reg tx_en
);
    localparam LONG = 64;
    localparam AW = 6;
    localparam REG_RAM = 1;
    localparam MAC_DST = 48'hFFFFFFFFFFFF;
    localparam MAC_SRC = 48'h020000000030;
    localparam IP_SRC = 32'hC0A80A1E;
    localparam IP_DST = 32'hC0A80A01;
    localparam PUERTO_SRC = 30000;
    localparam PUERTO_DST = 30001;
    localparam TTL = 64;

    reg [15:0] C_IP;
    reg [7:0] b_cab, b;
    reg activo = 0;
    reg [10:0] pos = 0;
    reg [15:0] ident, suma = 0;
    reg [2:0] tipo = 3'b101;
    reg [1:0] k_fcs;
    reg [31:0] nc;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            activo <= 0;
            pos <= 0;
            ident <= 0;
            C_IP <= $unsigned({{16{C_IP[15]}}, {2'sd16#4500}, LON_IP, id, 4'h4000, TTL, 4'h11,
                              {IP_SRC[31:16], IP_SRC[15:0]}, {IP_DST[31:16], IP_DST[15:0]},
                              PUERTO_SRC, PUERTO_DST, LON_UDP, 28'd0});
        end else if (!activo && envia) begin
            activo <= 1;
            pos <= 0;
            C_IP <= $unsigned({{16{C_IP[15]}}, {2'sd16#4500}, LON_IP, id, 4'h4000, TTL, 4'h11,
                              {IP_SRC[31:16], IP_SRC[15:0]}, {IP_DST[31:16], IP_DST[15:0]},
                              PUERTO_SRC, PUERTO_DST, LON_UDP, 28'd0});
        end else if (pos == 32'hFFFF_FFFF) begin
            activo <= 0;
            ident <= ident + 1;
        end else begin
            pos <= pos + 1;
        end

        b_cab <= octeto({{2{pos[5]}}, pos[4:0]}, ident, suma);
        k_fcs <= {pos[9], pos[8]};
        if (rst || !activo) tipo <= 3'b101;
        else case (pos)
            7: tipo <= 3'b001;
            default: begin
                if (pos < 8) tipo <= 3'b000;
                else if (pos < 42) tipo <= 3'b010;
                else if (pos < 66) tipo <= 3'b011;
                else if (pos < 79) tipo <= 3'b100;
            end
        endcase

        txd <= 8'h00;
        tx_en <= 0;

        case (tipo)
            3'b000: txd <= 8'h55;
            3'b001: txd <= 8'hD5;
            3'b100: begin
                k_fcs <= {pos[9], pos[8]};
                txd <= nc[(k_fcs*8 + 7) : (k_fcs*8)];
            end
        endcase
    end

    always @(posedge clk or posedge rst) begin
        if (rst) mem <= 64'h00;
        else if (escribe) mem[signed(dir)] <= dato;
        b <= mem[pos - 8 + REG_RAM];
    end

    assign ocupado = activo;

    function [15:0] u16(input integer v);
        return {16{v}};
    endfunction

    function [7:0] octeto(input integer k, input unsigned id, sm);
        parameter LON_IP = $left({{20, 8 + LONG}});
        parameter LON_UDP = $left({{8 + LONG}});
        reg [335:0] v;
        reg [9:0] r = 10'd0; // suma UDP = 0
        v = {MAC_DST, MAC_SRC, 4'h0, 4'h2, 4'h0,
             4'h4, u16(20 + 8 + LONG), id, 4'h4, 4'h0,
             TTL, 4'h1, u16(IP_SRC[31:16]), IP_SRC[15:0],
             u16(IP_DST[31:16]), IP_DST[15:0], PUERTO_SRC,
             PUERTO_DST, LON_UDP, 28'd0};
        r = v[335 - 8*k +: 8];
        return r;
    endfunction

endmodule
