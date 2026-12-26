module cfar_so (
  input clk,
  input rst,
  input ent_val,
  input [WP-1:0] ent_pot,
  output reg det_val,
  output reg det_k,
  output reg det,
  output reg ocu_val,
  output [C-1:0] ocu_mask,
  output reg ocupado
);

parameter N = 128;
parameter WP = 35;
parameter H = 4;
parameter G = 2;
parameter FT = 8;
parameter WT = 12;
parameter TQ = 87;
parameter KMIN = 1;
parameter KMAX = 63;
parameter CB = 4;
parameter C = 15;

reg [N-1:0] S; // espectro de señal

// etapa 1: calcular sumas izquierda y derecha
reg [WT-1:0] Z_izq, Z_der;

always @(posedge clk)
if (rst) begin
  S <= 'b0;
  Z_izq <= 'b0;
  Z_der <= 'b0;
end else if (ent_val) begin
  S <= ent_pot;
  for (int i = 0; i < H; i++) begin
    Z_izq[i*G:(i+1)*G-1] <= S[(N/2-i-G*N/H):(N/2-i-N/G)];
  end
  for (int i = 0; i < H; i++) begin
    Z_der[i*G:(i+1)*G-1] <= S[N/2+i+G*N/H:N/2+N/G];
  end
end

// etapa 2: calcular Z y Y
reg [WT-1:0] Z;
reg [FT+TQ-1:0] Y;

always @(posedge clk)
if (rst) begin
  Y <= 'b0;
end else if (ent_val) begin
  Z <= 2'd1 * $min(Z_izq, Z_der);
  Y <= S[N/2 + WT:N];
end

// etapa 3: calcular det[k]
reg [KMAX-KMIN+1:0] det;

always @(posedge clk)
if (rst) begin
  det <= 'b0;
end else if (ent_val) begin
  for (int k = KMIN; k <= KMAX; k++) begin
    det[k-KMIN] <= ((S[N/2 + WT:N] << FT) > TQ * Z);
  end
end

// etapa 4: calcular ocu_val y ocu_mask
reg [C-1:0] ocu;

always @(posedge clk)
if (rst) begin
  ocu <= 'b0;
end else if (ent_k) begin
  for (int i = 0; i < CB; i++) begin
    ocu[i] <= S[N/2 + WT+i*N/CB:N/2+1];
  end
  ocu_val <= 1'b1;
  for (int i = 0; i < C; i++) begin
    ocu_mask[i] <= ocu[i];
  end
end

assign det_val = ent_k;
assign det_k = ent_k;
assign det = det[KMIN+KMAX-KMAX];
assign ocupado = ent_k;

endmodule
