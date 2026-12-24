module cfar (
  input clk,
  input rst,
  input ent_val,
  input [integer(ceil(log2(real(N))))-1:0] ent_k,
  input [WP-1:0] ent_pot,
  output det_val,
  output reg [integer(ceil(log2(real(N))))-1:0] det_k,
  output det,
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

reg [WP-1:0] mem[N];
reg [B-1:0] k, dir, k0, k1, k2, k3;
reg [B-1:0] s;
reg ocu;
reg v0, pri0, ult0, v1, pri1, ult1, fin2, fin3, cierra;
reg [WP-1:0] q, y;
reg [WZ-1:0] z;
reg [WP+FT-1:0] lado_y;
reg [WZ+WT-1:0] lado_z;
wire mayor;

integer B;
integer WZ;
integer WP_B;
integer WT_B;
integer TQ_B;

initial begin
  $readmemh("tabla.hex", mem);
end

always @(posedge clk)
begin
  if (rst == '1) begin
    ocu <= '0';
  end else begin
    // memoria del espectro
    if (ent_val == '1) begin
      mem[to_integer(unsigned(ent_k))] <= ent_pot;
    end

    // etapa 0: bin k y lectura s (0: la celda; 1..H: izquierda; H+1..2H: derecha)
    v0 <= '0';
    if (ocu == '0) begin
      if (ent_val == '1' && unsigned(ent_k) == N - 1) begin
        ocu <= '1';
        k <= to_unsigned(KMIN, B);
        s <= 0;
      end
    end else begin
      v0 <= '1';
      if (s == 0) begin
        dir <= k;
      elsif (s <= H) begin
        dir <= k - to_unsigned(G + s, B); // módulo N
      else begin
        dir <= k + to_unsigned(G + s - H, B);
      end
      pri0 <= '1' when (s == 0) else '0';
      ult0 <= '1' when (s == 2 * H) else '0';
      k0 <= k;
      if (s == 2 * H) begin
        s <= 0;
        if (k == KMAX) begin
          ocu <= '0';
        end else begin
          k <= k + 1;
        end
      end else begin
        s <= s + 1;
      end
    end

    // etapa 1: lectura
    q <= unsigned(mem[to_integer(dir)]);
    v1 <= v0 && !rst;
    pri1 <= pri0;
    ult1 <= ult0;
    k1 <= k0;

    // etapa 2: Y y la suma Z
    if (v1 == '1) begin
      if (pri1 == '1) begin
        y <= q;
        z <= (others => '0');
      end else begin
        z <= z + q;
      end
    end
    fin2 <= v1 && ult1 && !rst;
    k2 <= k1;

    // etapa 3: los dos lados de la comparación
    lado_y <= shift_left(resize(y, WP + FT), FT);
    lado_z <= z * to_unsigned(TQ, WT);
    fin3 <= fin2 && !rst;
    k3 <= k2;

    // etapa 4: decisión y máscara
    mayor <= '1 when (lado_y > lado_z) else '0';
    det_val <= fin3 && !rst;
    det_k <= std_logic_vector(k3);
    det <= mayor;
    if (rst == '1) begin
      dets <= (others => '0');
    end else begin
      if (fin3 == '1) begin
        dets[to_integer(k3)] <= mayor;
      end
    end
    cierra <= fin3 && (k3 ?= KMAX) && !rst;
    ocu_val <= cierra;
    if (cierra == '1) begin
      for (ch = 0; ch < C; ch++) begin
        ocu_mask[ch] <= dets[CB*ch+CB-1:CB*ch];
      end
    end
  end
end

assign ocupado = ocu;

endmodule
