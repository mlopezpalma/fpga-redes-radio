module udp_tx (
  input  clk,
  input  rst,
  input  escribe,
  input  [AW-1:0] dir,
  input  [7:0] dato,
  input  envia,
  output ocupado,
  output [7:0] txd,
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

reg [7:0] mem[2**AW-1:0];
reg [7:0] leido, leido2, b_cab, b;
reg ocupado;
reg activo;
reg [10:0] pos;
reg [15:0] ident, suma;
reg [2:0] tipo;
reg [1:0] k_fcs;
reg [31:0] nc;

function u16(v);
  input v;
  reg [15:0] resultado;
  resultado = $signed(v);
  return resultado[15:0];
endfunction

function pliega(s);
  input s;
  reg [15:0] t;
  t = (s[15:0]) + ((s >> 16) & 0xFFFF);
  return {t[15:8], t[7:0]};
endfunction

function suma_fija();
  reg [31:0] resultado;
  resultado = $signed(16'h4500 + 20 + 8 + LONG + 16'h4000 + TTL*256 + 17) +
    {IP_SRC[15:0], IP_SRC[7:0]} +
    {IP_DST[15:0], IP_DST[7:0]};
  return pliega(resultado);
endfunction

reg [15:0] C_IP;

always @(posedge clk)
begin
  if (rst == 1) begin
    activo <= 0;
    pos <= 0;
    ident <= 0;
  end else if (activo == 0 && envia == 1) begin
    activo <= 1;
    pos <= 0;
    C_IP = suma_fija();
    suma = ~C_IP + C_IP[15:0];
  end else if (pos == TOT-1) begin
    activo <= 0;
    ident <= ident + 1;
  end else begin
    pos <= pos + 1;
  end

  b_cab = octeto(to_integer(resize(pos-CAB, AW)), ident, suma);
  k_fcs = resize(pos-(CAB+LONG), 2);

  if (rst == 1 || activo == 0) tipo <= 3'd5; // NADA
  else begin
    case ({pos[9:8], pos[7:6]})
      3'b000: tipo <= 3'd0; // PRE
      3'b001: tipo <= 3'd1; // SFD
      3'b010: tipo <= 3'd2; // CABE
      3'b011: tipo <= 3'd3; // CARGA
      default: tipo <= 3'd4; // FCS
    endcase
  end

  tx_en <= 1 when (tipo == 3'd5) else 0;
  case (tipo)
    3'd0: txd <= 8'h55;
    3'd1: txd <= 8'hD5;
    3'd4: txd <= nc[8*k_fcs+7:8*k_fcs];
    default: txd <= b;
  endcase
end

reg [6:0] k;

function octeto(k, id, sm);
  input [5:0] k;
  input [15:0] id, sm;
  reg [7:0] resultado;
  reg [335:0] v;
  begin
    v = {MAC_DST, MAC_SRC, 8'h00, 16'h4500,
         {id[7:4], 8'd0}, 16'h4000, {TTL[7:0], 3'd1},
         sm, IP_SRC, IP_DST, {PUERTO_SRC[15:8],
                              PUERTO_SRC[7:0]},
         {PUERTO_DST[15:8], PUERTO_DST[7:0]}, 16'h0000};
    for (i = 0; i <= 41; i++) begin
      if (k == i) resultado = v[335-8*i+7:328-8*i];
    end
    return resultado;
  endfunction

always @(posedge clk)
begin
  if (escribe == 1) mem[to_integer(unsigned(dir))] <= dato;

  leido <= mem[to_integer(resize(pos-CAB+REG_RAM, AW))];
  leido2 <= leido;
end

always @(posedge clk)
begin
  ocupado <= activo;
  nc = crc32(clk, rst, inicio, b, dato_val, crc);
end

reg inicio;
reg dato_val;

function crc32(
  input clk,
  input rst,
  input inicio,
  input [7:0] dato,
  input dato_val,
  output [31:0] crc
);

reg [8:0] k_fcs;
reg [31:0] nc;

always @(posedge clk)
begin
  if (rst == 1) begin
    k_fcs <= 2'd0;
    nc <= 32'h00000000;
  end else if (inicio == 1) begin
    nc <= dato_val ? {dato, nc[31:8]} : nc;
  end else begin
    nc <= nc + {nc[7], nc[6:0]};
  end

  crc <= nc;
endfunction

reg [2:0] estado;

always @(posedge clk)
begin
  if (rst == 1) estado <= 3'd5; // NADA
  else begin
    case ({pos[9:8], pos[7:6]})
      3'b000: estado <= 3'd0; // PRE
      3'b001: estado <= 3'd1; // SFD
      3'b010: estado <= 3'd2; // CABE
      3'b011: estado <= 3'd3; // CARGA
      default: estado <= 3'd4; // FCS
    endcase
  end

endmodule
