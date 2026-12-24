module cfar #(
    parameter N = 128,
    parameter WP = 35,
    parameter H = 4,
    parameter G = 2,
    parameter FT = 8,
    parameter WT = 12,
    parameter TQ = 87,
    parameter KMIN = 1,
    parameter KMAX = 63,
    parameter CB = 4,
    parameter C = 15
) (
    input wire clk, rst,
    input wire ent_val,
    input wire [integer(ceil(log2(real(N))))-1:0] ent_k,
    input wire [WP-1:0] ent_pot,
    output reg det_val,
    output reg [integer(ceil(log2(real(N))))-1:0] det_k,
    output reg det,
    output reg ocu_val,
    output reg [C-1:0] ocu_mask,
    output reg ocupado
);
  localparam B = integer(ceil(log2(real(N))));
  localparam WZ = WP + integer(ceil(log2(real(2 * H))));
  logic [WP-1:0] mem [0:N-1];
  logic [B-1:0] k, dir, k0, k1, k2, k3;
  logic s, v0, pri0, ult0, v1, pri1, ult1, fin2, fin3, cierra;
  logic [WP-1:0] q, y;
  logic [WZ-1:0] z;
  logic [WP+FT-1:0] lado_y;
  logic [WZ+WT-1:0] lado_z;
  logic [N/2-1:0] dets;

  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      ocu <= 0;
      k <= {B{1'b0}};
      s <= 0;
    end else begin
      v0 <= 0;
      if (ent_val && ent_k == N-1) begin
        ocu <= 1;
        k <= KMIN;
        s <= 0;
      end
      if (!rst) begin
        v0 <= 1;
        dir <= k;
        if (s < H) begin
          dir <= k - {B{1'b0}} + G + s;
        end else if (s > H) begin
          dir <= k + {B{1'b0}} + G + s - H;
        end
        pri0 <= 1'b1 when s == 0 else 1'b0;
        ult0 <= 1'b1 when s >= 2*H else 1'b0;
        if (s == 2*H) begin
          s <= 0;
          k <= k + 1;
        end else begin
          s <= s + 1;
        end
      end
    end
  end

  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      q <= {WP{1'b0}};
      v1 <= 0;
      pri1 <= 0;
      ult1 <= 0;
      k1 <= {B{1'b0}};
    end else begin
      if (!rst && ent_val) begin
        mem[ent_k] <= ent_pot;
      end
      q <= mem[dir];
      v1 <= v0 & ~rst;
      pri1 <= pri0;
      ult1 <= ult0;
      k1 <= k0;
    end
  end

  always_ff @(posedge clk or posedge rst) begin
    if (!rst && v1) begin
      y <= q;
      z <= {WZ{1'b0}};
      if (pri1) begin
        z <= {WZ{1'b0}};
      end else begin
        z <= z + q;
      end
    end
  end

  always_ff @(posedge clk or posedge rst) begin
    if (!rst && v1 & ult1) begin
      fin2 <= 1;
      k2 <= k1;
    end
  end

  always_ff @(posedge clk or posedge rst) begin
    if (fin2) begin
      lado_y <= {WP+FT{y[0]}} << FT;
      lado_z <= z * TQ;
      fin3 <= fin2 & ~rst;
      k3 <= k2;
    end
  end

  always_ff @(posedge clk or posedge rst) begin
    if (!rst && fin3) begin
      dets[k3] <= (lado_y > lado_z);
      cierra <= fin3 & (k3 == KMAX) & ~rst;
    end
  end

  assign det_val = cierra;
  assign det_k = k3;
  assign det = dets[KMIN];
  assign ocu_val = cierra;

  always_ff @(posedge clk or posedge rst) begin
    if (cierra) begin
      for (integer ch = 1; ch <= C; ch = ch + 1) begin
        ocu_mask[ch-1] <= dets[(CB*ch)-1] | dets[CB*ch] | dets[(CB*ch)+1];
      end
    end
  end

  assign ocupado = ocu_val;
endmodule
