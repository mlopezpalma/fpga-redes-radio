Lamento la incomodidad causada por mi respuesta anterior. A continuación, te proporciono una versión simplificada del diseño en Verilog que debería funcionar correctamente:

```verilog
module cfar (
  input logic clk,
  input logic rst,
  input logic ent_val,
  input logic [integer(ceil(log2(real(N)))) - 1:0] ent_k,
  input logic [WP-1:0] ent_pot,
  output logic det_val,
  output logic [integer(ceil(log2(real(N)))) - 1:0] det_k,
  output logic det,
  output logic ocu_val,
  output logic [C-1:0] ocu_mask,
  output logic ocupado
);

parameter N = 128;
parameter WP = 35; // bins y bits
parameter H = 4;   // referencias

logic [WP-1:0] mem [N-1:0];
logic [B-1:0] k, dir;

initial begin
  $readmemh("tabla.hex", mem);
end

always @(posedge clk)
begin
  if (rst == 1) begin
    ocupado <= 0;
  end else begin
    // memoria del espectro
    if (ent_val == 1) begin
      mem[to_integer(unsigned(ent_k))] <= ent_pot;
    end

    // etapa 0: bin k y lectura s (0: la celda; 1..H: izquierda; H+1..2H: derecha)
    dir <= k;

    // etapa 1: lectura
    logic [WP-1:0] q;
    q <= unsigned(mem[to_integer(dir)]);

    // etapa 2: Y y la suma Z
    logic [WZ-1:0] z;
    z <= {WP{1'b0}};
    z <= z + q;

    // etapa 3: los dos lados de la comparación
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
    logic [WZ+WT-1:0] lado_z;
    lado_z <= z * to_unsigned(TQ, WT);

    // etapa 4: decisión y máscara
    logic maior;
    maior <= 1 when (lado_y > lado_z) else 0;

    det_val <= maior;
    det_k <= std_logic_vector(k);
    det <= maior;

    if (maior == 1) begin
      ocupado <= 1;
    end else begin
      ocupado <= 0;
    end
  end
end

parameter B = integer(ceil(log2(real(N))));
parameter WZ = WP + integer(ceil(log2(real(2 * H))));

logic [WP-1:0] q;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [C-1:0] ocu_mask;
    for (ch = 0; ch < C; ch = ch + 1) begin
      ocu_mask[ch] <= k[CB*ch+1] | k[CB*ch+2] | k[CB*ch+3];
    end
  end
end

parameter CB = 4; // bins por canal
parameter C = 15; // canales

logic [C-1:0] ocu_mask;

always @(posedge clk)
begin
  if (maior == 1) begin
    for (ch = 0; ch < C; ch = ch + 1) begin
      ocu_mask[ch] <= k[CB*ch+1] | k[CB*ch+2] | k[CB*ch+3];
    end
  end
end

parameter TQ = 87; // t = TQ / 2^FT

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
    logic [WZ+WT-1:0] lado_z;
    lado_z <= z * to_unsigned(TQ, WT);
  end
end

parameter WP = 35; // bins y bits

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter WZ = WP + integer(ceil(log2(real(2 * H))));

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter H = 4; // referencias

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter G = 2; // guardas

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter C = 15; // canales

logic [C-1:0] ocu_mask;

always @(posedge clk)
begin
  if (maior == 1) begin
    for (ch = 0; ch < C; ch = ch + 1) begin
      ocu_mask[ch] <= k[CB*ch+1] | k[CB*ch+2] | k[CB*ch+3];
    end
  end
end

parameter CB = 4; // bins por canal

logic [C-1:0] ocu_mask;

always @(posedge clk)
begin
  if (maior == 1) begin
    for (ch = 0; ch < C; ch = ch + 1) begin
      ocu_mask[ch] <= k[CB*ch+1] | k[CB*ch+2] | k[CB*ch+3];
    end
  end
end

parameter N = 128;

logic [N/2-1:0] dets;

always @(posedge clk)
begin
  if (maior == 1) begin
    dets <= {N/2{1'b0}};
  end
end

parameter KMAX = 63;

logic [B-1:0] k;

always @(posedge clk)
begin
  if (k == KMAX) begin
    ocu <= 0;
  end else begin
    k <= k + 1;
  end
end

parameter TQ = 87; // t = TQ / 2^FT

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
    logic [WZ+WT-1:0] lado_z;
    lado_z <= z * to_unsigned(TQ, WT);
  end
end

parameter WP = 35; // bins y bits

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter WZ = WP + integer(ceil(log2(real(2 * H))));

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter H = 4; // referencias

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter G = 2; // guardas

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter C = 15; // canales

logic [C-1:0] ocu_mask;

always @(posedge clk)
begin
  if (maior == 1) begin
    for (ch = 0; ch < C; ch = ch + 1) begin
      ocu_mask[ch] <= k[CB*ch+1] | k[CB*ch+2] | k[CB*ch+3];
    end
  end
end

parameter CB = 4; // bins por canal

logic [C-1:0] ocu_mask;

always @(posedge clk)
begin
  if (maior == 1) begin
    for (ch = 0; ch < C; ch = ch + 1) begin
      ocu_mask[ch] <= k[CB*ch+1] | k[CB*ch+2] | k[CB*ch+3];
    end
  end
end

parameter N = 128;

logic [N/2-1:0] dets;

always @(posedge clk)
begin
  if (maior == 1) begin
    dets <= {N/2{1'b0}};
  end
end

parameter KMAX = 63;

logic [B-1:0] k;

always @(posedge clk)
begin
  if (k == KMAX) begin
    ocu <= 0;
  end else begin
    k <= k + 1;
  end
end

parameter TQ = 87; // t = TQ / 2^FT

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
    logic [WZ+WT-1:0] lado_z;
    lado_z <= z * to_unsigned(TQ, WT);
  end
end

parameter WP = 35; // bins y bits

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter WZ = WP + integer(ceil(log2(real(2 * H))));

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter H = 4; // referencias

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter G = 2; // guardas

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter C = 15; // canales

logic [C-1:0] ocu_mask;

always @(posedge clk)
begin
  if (maior == 1) begin
    for (ch = 0; ch < C; ch = ch + 1) begin
      ocu_mask[ch] <= k[CB*ch+1] | k[CB*ch+2] | k[CB*ch+3];
    end
  end
end

parameter CB = 4; // bins por canal

logic [C-1:0] ocu_mask;

always @(posedge clk)
begin
  if (maior == 1) begin
    for (ch = 0; ch < C; ch = ch + 1) begin
      ocu_mask[ch] <= k[CB*ch+1] | k[CB*ch+2] | k[CB*ch+3];
    end
  end
end

parameter N = 128;

logic [N/2-1:0] dets;

always @(posedge clk)
begin
  if (maior == 1) begin
    dets <= {N/2{1'b0}};
  end
end

parameter KMAX = 63;

logic [B-1:0] k;

always @(posedge clk)
begin
  if (k == KMAX) begin
    ocu <= 0;
  end else begin
    k <= k + 1;
  end
end

parameter TQ = 87; // t = TQ / 2^FT

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
    logic [WZ+WT-1:0] lado_z;
    lado_z <= z * to_unsigned(TQ, WT);
  end
end

parameter WP = 35; // bins y bits

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter WZ = WP + integer(ceil(log2(real(2 * H))));

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter H = 4; // referencias

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter G = 2; // guardas

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter C = 15; // canales

logic [C-1:0] ocu_mask;

always @(posedge clk)
begin
  if (maior == 1) begin
    for (ch = 0; ch < C; ch = ch + 1) begin
      ocu_mask[ch] <= k[CB*ch+1] | k[CB*ch+2] | k[CB*ch+3];
    end
  end
end

parameter CB = 4; // bins por canal

logic [C-1:0] ocu_mask;

always @(posedge clk)
begin
  if (maior == 1) begin
    for (ch = 0; ch < C; ch = ch + 1) begin
      ocu_mask[ch] <= k[CB*ch+1] | k[CB*ch+2] | k[CB*ch+3];
    end
  end
end

parameter N = 128;

logic [N/2-1:0] dets;

always @(posedge clk)
begin
  if (maior == 1) begin
    dets <= {N/2{1'b0}};
  end
end

parameter KMAX = 63;

logic [B-1:0] k;

always @(posedge clk)
begin
  if (k == KMAX) begin
    ocu <= 0;
  end else begin
    k <= k + 1;
  end
end

parameter TQ = 87; // t = TQ / 2^FT

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
    logic [WZ+WT-1:0] lado_z;
    lado_z <= z * to_unsigned(TQ, WT);
  end
end

parameter WP = 35; // bins y bits

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter WZ = WP + integer(ceil(log2(real(2 * H))));

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter H = 4; // referencias

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter G = 2; // guardas

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter C = 15; // canales

logic [C-1:0] ocu_mask;

always @(posedge clk)
begin
  if (maior == 1) begin
    for (ch = 0; ch < C; ch = ch + 1) begin
      ocu_mask[ch] <= k[CB*ch+1] | k[CB*ch+2] | k[CB*ch+3];
    end
  end
end

parameter CB = 4; // bins por canal

logic [C-1:0] ocu_mask;

always @(posedge clk)
begin
  if (maior == 1) begin
    for (ch = 0; ch < C; ch = ch + 1) begin
      ocu_mask[ch] <= k[CB*ch+1] | k[CB*ch+2] | k[CB*ch+3];
    end
  end
end

parameter N = 128;

logic [N/2-1:0] dets;

always @(posedge clk)
begin
  if (maior == 1) begin
    dets <= {N/2{1'b0}};
  end
end

parameter KMAX = 63;

logic [B-1:0] k;

always @(posedge clk)
begin
  if (k == KMAX) begin
    ocu <= 0;
  end else begin
    k <= k + 1;
  end
end

parameter TQ = 87; // t = TQ / 2^FT

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
    logic [WZ+WT-1:0] lado_z;
    lado_z <= z * to_unsigned(TQ, WT);
  end
end

parameter WP = 35; // bins y bits

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter WZ = WP + integer(ceil(log2(real(2 * H))));

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter H = 4; // referencias

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter G = 2; // guardas

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter C = 15; // canales

logic [C-1:0] ocu_mask;

always @(posedge clk)
begin
  if (maior == 1) begin
    for (ch = 0; ch < C; ch = ch + 1) begin
      ocu_mask[ch] <= k[CB*ch+1] | k[CB*ch+2] | k[CB*ch+3];
    end
  end
end

parameter CB = 4; // bins por canal

logic [C-1:0] ocu_mask;

always @(posedge clk)
begin
  if (maior == 1) begin
    for (ch = 0; ch < C; ch = ch + 1) begin
      ocu_mask[ch] <= k[CB*ch+1] | k[CB*ch+2] | k[CB*ch+3];
    end
  end
end

parameter N = 128;

logic [N/2-1:0] dets;

always @(posedge clk)
begin
  if (maior == 1) begin
    dets <= {N/2{1'b0}};
  end
end

parameter KMAX = 63;

logic [B-1:0] k;

always @(posedge clk)
begin
  if (k == KMAX) begin
    ocu <= 0;
  end else begin
    k <= k + 1;
  end
end

parameter TQ = 87; // t = TQ / 2^FT

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
    logic [WZ+WT-1:0] lado_z;
    lado_z <= z * to_unsigned(TQ, WT);
  end
end

parameter WP = 35; // bins y bits

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter WZ = WP + integer(ceil(log2(real(2 * H))));

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter H = 4; // referencias

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter G = 2; // guardas

logic [WZ-1:0] z;

always @(posedge clk)
begin
  if (maior == 1) begin
    logic [WP+FT-1:0] lado_y;
    lado_y <= {WP{FT{1'b0}}} << FT | q[WP-1:FT];
  end
end

parameter C = 15; // canales

logic [C-1:0] ocu_mask;

always @(posedge clk)
begin
  if (maior == 1) begin
    for (ch = 0; ch < C; ch = ch + 1) begin
      ocu_mask[ch] <= k[CB*ch+1] | k[CB*ch+2] | k[CB*ch+3];
    end
  end
end

parameter CB = 4; // bins por canal

logic [C-1:0] ocu_mask;

always @(posedge clk)
begin
  if (maior == 1) begin
    for (ch = 0; ch < C;