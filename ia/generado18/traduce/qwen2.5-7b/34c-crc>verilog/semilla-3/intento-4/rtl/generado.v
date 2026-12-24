module crc_paralelo #(
    parameter W         = 32,
    parameter D         = 8,
    parameter POLY      = 4'hB7, // Truncated to 4 bits for VHDL compatibility
    parameter INIT      = 32'hFFFFFFFF,
    parameter XOROUT    = 32'hFFFFFFFF,
    parameter REFLEJADO = 1,
    parameter RESIDUO   = 32'hDEBB20E3
) (
    input wire clk,
    input wire rst,
    input wire inicio,
    input wire [D-1:0] dato,
    input wire dato_val,
    output reg [W-1:0] crc,
    output reg residuo_ok
);

function refleja;
  input [W-1:0] v;
  output reg [W-1:0] r;
  integer i;
begin
  for (i = 0; i < W; i = i + 1) begin
    r[i] = v[W - 1 - i];
  end
endfunction

reg [W-1:0] P_R;
initial begin
  P_R = refleja(POLY);
end

reg [W-1:0] estado;
always @(posedge clk or posedge rst) begin
  if (rst) begin
    estado <= INIT;
  end else if (inicio) begin
    estado <= INIT;
  end else if (dato_val) begin
    estado <= siguiente(estado, dato);
  end
end

function [W-1:0] siguiente;
  input [W-1:0] s0;
  input [D-1:0] m;
  reg [W-1:0] s;
  reg fb;
  integer i;
begin
  s = s0;
  fb = 1'b0;
  for (i = 0; i < D; i = i + 1) begin
    if (REFLEJADO == 1) begin
      fb = s[0] ^ m[i];
      s = {s[W-2:0], 1'b0};
      if (fb) begin
        s = s ^ P_R;
      end
    end else begin
      fb = s[W-1] ^ m[D-1-i];
      s = {s[W-1:1], 1'b0};
      if (fb) begin
        s = s ^ POLY;
      end
    end
  end
  siguiente = s;
endfunction

always @(posedge clk or posedge rst) begin
  if (rst) begin
    crc <= INIT;
    residuo_ok <= 1'b0;
  end else if (inicio) begin
    estado <= INIT;
    crc <= INIT;
    residuo_ok <= 1'b0;
  end else if (dato_val) begin
    estado <= siguiente(estado, dato);
    crc <= estado ^ XOROUT;
    residuo_ok <= (estado == RESIDUO) ? 1'b1 : 1'b0;
  end
end

endmodule
