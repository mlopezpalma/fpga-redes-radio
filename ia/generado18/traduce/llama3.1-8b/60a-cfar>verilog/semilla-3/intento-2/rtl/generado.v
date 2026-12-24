module cfar (
  input clk,
  input rst,
  input ent_val,
  input [integer(ceil(log2(real(N)))) - 1:0] ent_k,
  input [WP-1:0] ent_pot,
  output reg det_val,
  output reg [integer(ceil(log2(real(N)))) - 1:0] det_k,
  output reg det,
  output ocu_val,
  output [C-1:0] ocu_mask,
  output ocupado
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

reg [WP-1:0] mem [N-1:0];
reg [B-1:0] k, dir, k0, k1, k2, k3;
reg [WZ-1:0] z;
reg [WP+FT-1:0] lado_y;
reg [WZ+WT-1:0] lado_z;
reg v0, pri0, ult0, v1, pri1, ult1, fin2, fin3, cierra;
reg q, y;

integer s;

always @(posedge clk)
begin
  if (rst == 1) begin
    ocu <= 0;
    k <= 0;
  end else if (ocu == 0) begin
    if (ent_val == 1 && ent_k == N - 1) begin
      ocu <= 1;
      k <= KMIN;
      s <= 0;
    end
  end else begin
    v0 <= 1;
    if (s == 0) dir <= k;
    else if (s <= H) dir <= k - G + s;
    else dir <= k + G - H + s;
    pri0 <= 1 when (s == 0) else 0;
    ult0 <= 1 when (s == 2 * H) else 0;
    k0 <= k;
    if (s == 2 * H) begin
      s <= 0;
      if (k == KMAX) ocu <= 0;
      else k <= k + 1;
    end else begin
      s <= s + 1;
    end
  end

  q <= mem[dir];
  v1 <= v0 & ~rst;
  pri1 <= pri0;
  ult1 <= ult0;
  k1 <= k0;

  if (v1 == 1) begin
    if (pri1 == 1) y <= q;
    else z <= z + q;
  end
  fin2 <= v1 & ult1 & ~rst;
  k2 <= k1;

  lado_y <= {y[WZ-1:WP], y[FT-1:0]};
  lado_z <= z * TQ;
  fin3 <= fin2 & ~rst;
  k3 <= k2;

  maior <= (lado_y > lado_z);

  det_val <= fin3 & ~rst;
  det_k <= $signed(k3);
  det <= maior;
  if (rst == 1) dets <= {N/2{1'b0}};
  else if (fin3 == 1) begin
    dets[k3] <= maior;
  end
  cierra <= fin3 & (k3 == KMAX) & ~rst;
  ocu_val <= cierra;

  if (cierra == 1) begin
    for (i = 0; i < C; i++) begin
      ocu_mask[i] <= dets[CB*i + CB-1] | dets[CB*i + CB] | dets[CB*i + CB+1];
    end
  end

  if (ent_val == 1) mem[to_integer(k)] <= ent_pot;
end

initial begin
  $readmemh("cfar.hex", mem);
end

assign ocupado = ocu;

always @(posedge clk)
begin
  if (rst == 1) dets <= {N/2{1'b0}};
  else if (fin3 == 1) dets[k3] <= maior;
end

reg [N/2-1:0] dets;
reg ocu;

initial begin
  $readmemh("cfar.hex", mem);
end

endmodule
