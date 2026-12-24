module udp_tx(
    input wire clk, rst,
    input wire escribe,
    input wire [5:0] dir,
    input wire [7:0] dato,
    input wire envia,
    output reg ocupado,
    output reg [7:0] txd,
    output reg tx_en
);

parameter LONG = 64;
parameter AW = 6;
parameter REG_RAM = 1;
localparam MAC_DST = 48'hFFFFFFFFFFFF;
localparam MAC_SRC = 48'h020000000030;
localparam IP_SRC = 32'hC0A80A1E;
localparam IP_DST = 32'hC0A80A01;
parameter PUERTO_SRC = 30000;
parameter PUERTO_DST = 30001;
parameter TTL = 64;

reg [15:0] C_IP, ident, suma;
reg [10:0] pos;
reg [2:0] tipo;
reg [8:0] k_fcs;
reg [31:0] nc;
reg inicio, dato_val;

localparam PRE = 3'b000;
localparam SFD = 3'b001;
localparam CABE = 3'b010;
localparam CARGA = 3'b011;
localparam FCS = 3'b100;
localparam NADA = 3'b101;

reg [7:0] b_cab, leido, leido2, b;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        ocupado <= 0;
        pos <= 0;
        ident <= 0;
        suma <= 0;
        tipo <= NADA;
        k_fcs <= 0;
        nc <= 32'h00000000;
        inicio <= 0;
        dato_val <= 0;
    end else begin
        if (escribe) begin
            mem[signed(dir)] <= dato;
        end
        leido <= mem[pos - 8 + REG_RAM];
        leido2 <= leido;
        
        if (!rst && !activo) begin
            if (envia) begin
                activo <= 1;
                pos <= 0;
                suma <= {C_IP[15:0], C_IP[31:16]} + {ident, ident[15:0]};
                k_fcs <= 2'b00;
                inicio <= 1;
            end
        end else if (pos == 47) begin
            activo <= 0;
            ident <= ident + 1;
        end else begin
            pos <= pos + 1;
        end
        
        p = pos;
        
        b_cab <= octeto(pos - 8, ident, suma);
        k_fcs <= {pos[6:4], 2'b0};
        case (pos)
            7: tipo <= SFD;
            9: tipo <= CABE;
            15: tipo <= CARGA;
            39: tipo <= FCS;
            default: tipo <= NADA;
        endcase
        
        tx_en <= (tipo != NADA);
        
        case (tipo)
            PRE: txd <= 8'h55;
            SFD: txd <= 8'hD5;
            FCS: txd <= nc[7 + k_fcs*8 : 0];
            default: txd <= b;
        endcase
    end
end

function [16:0] u16(input integer v);
    return {v[15:0], v[31:16]};
endfunction

function unsigned pliega(input unsigned s);
    variable t : unsigned(17 downto 0);
    begin
        t = {2'b0, s} + {2'b0, s >> 16};
        return {t[15:0], t[17]};
    end
endfunction

function [15:0] suma_fija();
    variable s : unsigned(31 downto 0);
    begin
        s = u16(20 + 8 + LONG) + u16(8 + LONG) +
            u16(TTL * 256) + IP_SRC[31:16] + IP_SRC[15:0] +
            IP_DST[31:16] + IP_DST[15:0];
        return pliega(s);
    end
endfunction

function [7:0] octeto(input integer k, input unsigned id, sm);
    constant LON_IP  = {20 + 8 + LONG};
    constant LON_UDP = {8 + LONG};
    variable v : logic[335:0];
    variable r : byte = 8'h00;
    begin
        v = {
            MAC_DST, MAC_SRC, 4'h0, 4'h1,
            20'h4500, LON_IP, id, 20'h4000,
            TTL, 4'h11,
            sm[15:0], IP_SRC, IP_DST,
            PUERTO_SRC, PUERTO_DST, LON_UDP, 8'h0
        };
        for (integer i = 0; i < 42; i = i + 1) begin
            if (k == i) then r = v[335 - 8 * i : 328 - 8 * i];
        end
        return r;
    end
endfunction

reg [7:0] mem [64];

endmodule
