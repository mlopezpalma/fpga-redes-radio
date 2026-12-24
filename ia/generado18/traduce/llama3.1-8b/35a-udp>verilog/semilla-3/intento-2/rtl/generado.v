module udp_tx (
    input  clk,
    input  rst,
    input  escribe,
    input [AW - 1 : 0] dir,
    input [7 : 0] dato,
    input  envia,
    output ocupado,
    output [7 : 0] txd,
    output tx_en
);

parameter LONG = 64;
parameter AW = 6;
parameter REG_RAM = 1;
parameter MAC_DST = 48'hFFFFFFFFFFFF;
parameter MAC_SRC = 48'h020000000030;
parameter IP_SRC = 32'hC0A80A1E;
parameter IP_DST = 32'hC0A80A01;
parameter PUERTO_SRC = 30000;
parameter PUERTO_DST = 30001;
parameter TTL = 64;

reg [7 : 0] mem [2**AW - 1 : 0];
reg ocupado, activo;
reg [10 : 0] pos;
reg [15 : 0] ident, suma;
reg [2 : 0] tipo;
reg [1 : 0] k_fcs;
wire [31 : 0] nc;

always @(posedge clk)
begin
    if (rst == 1) begin
        activo <= 0;
        pos <= 0;
        ident <= 0;
    end else if (activo == 0 && envia == 1) begin
        activo <= 1;
        pos <= 0;
        suma <= ~(((C_IP << 16) + ident));
    end else if (pos == TOT - 1) begin
        activo <= 0;
        ident <= ident + 1;
    end else begin
        pos <= pos + 1;
    end

    ocupado <= activo;

    b_cab <= octeto(to_integer(resize(pos - 8, AW)), ident, suma);
    k_fcs <= resize(pos - (CAB + LONG), 2);

    case (tipo)
        PRE: begin
            txd <= 8'h55;
        end
        SFD: begin
            txd <= 8'd5;
        end
        FCS: begin
            txd <= nc[8 * to_integer(k_fcs) + 7 : 8 * to_integer(k_fcs)];
        end
        NADA: begin
            txd <= 8'h00;
        end
        default: begin
            txd <= b;
        end
    endcase

    tx_en <= (tipo != NADA) ? 1'b1 : 1'b0;

end

reg [335 : 0] v;
function octeto(input k, id, sm);
input [15 : 0] id, sm;
output reg [7 : 0];
begin
    v = {MAC_DST, MAC_SRC, 8'h0800,
         16'h4500,
         {id[7 : 4], 8'b0},
         16'h4000,
         {TTL[3 : 0], 8'b0},
         11'h0000,
         sm,
         IP_SRC,
         IP_DST,
         {PUERTO_SRC, PUERTO_DST},
         {id[3 : 0], 8'b0}};

    for (i = 41; i >= 0; i--) begin
        if (k == i) begin
            octeto = v[335 - 8 * i +: 8];
        end
    end

endfunction

reg [7 : 0] b;

always @(posedge clk)
begin
    if (escribe == 1) begin
        mem[dir] <= dato;
    end

    leido <= mem[to_integer(resize(pos - CAB + REG_RAM, AW))];
    b <= (REG_RAM == 1) ? leido2 : leido;

end

function pliega(input s);
input [31 : 0] s;
output reg [15 : 0];
begin
    t = {s[15 : 0], s[31 : 16]};
    pliega = (t[15 : 0] + t[16]);
endfunction

function suma_fija();
output reg [15 : 0];
begin
    s = 32'h4500 + 20 + 8 + LONG + 16'h4000 + TTL * 256 + 17;
    s = s + {IP_SRC[31 : 16], IP_SRC[15 : 0]};
    s = s + {IP_DST[31 : 16], IP_DST[15 : 0]};
    suma_fija = pliega(s);
endfunction

reg [15 : 0] C_IP;

initial begin
    C_IP <= suma_fija;
end

// CRC-32 de 8 bits por ciclo de hdl/29c-crc
wire inicio, dato_val;
reg [31 : 0] nc;

always @(posedge clk)
begin
    inicio <= (tipo == SFD) ? 1'b1 : 1'b0;
    dato_val <= (tipo == CABE || tipo == CARGA) ? 1'b1 : 1'b0;

    crc32: entity work.crc_paralelo
        port map (clk, rst, inicio, b, dato_val, nc);

end

endmodule
