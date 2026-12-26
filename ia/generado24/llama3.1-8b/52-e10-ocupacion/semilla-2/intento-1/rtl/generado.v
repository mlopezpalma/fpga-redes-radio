module sistolico_ocup #(
  parameter N = 4,
  parameter W = 8,
  parameter ACC = 24
) (
  input clk,
  input rst,
  input ent_val,
  input [N*W-1:0] a_col,
  input [N*W-1:0] b_fila,
  output reg sal_val,
  output [N*N*ACC-1:0] c,
  output [31:0] total,
  output [31:0] utiles
);

reg [2:N-1] latencia PE;
reg [$clog2(N)-1:0] k;
reg [$clog2(N)-1:0] i;
reg [$clog2(N)-1:0] j;
reg [$clog2(N)-1:0] k_pe;

reg [N*W-1:0] producto_pe;
reg [$clog2(N*N)-1:0] ciclo_actual;
reg [$clog2(N*N)-1:0] ciclo_mac_actual;
reg [$clog2(ACC)-1:0] suma;

always @(posedge clk)
  if (rst)
    begin
      sal_val <= 0;
      c <= 0;
      total <= 0;
      utiles <= 0;
    end

  else
    begin
      // Calcula la latencia de cada PE
      for (int i = 2; i < N; i++)
        begin
          PE[i] <= k + i + R;
        end

      // Actualiza el ciclo actual
      if (ent_val)
        begin
          ciclo_actual <= k_pe + i_pe + j_pe;

          // Calcula la suma del producto en cada PE
          for (int i = 0; i < N; i++)
            begin
              producto_pe[i] <= a_col[k_pe + i] * b_fila[j_pe];
            end

          // Actualiza la suma del acumulador
          suma <= 0;
          for (int i = 0; i < N; i++)
            begin
              suma <= suma + producto_pe[i];
            end

          // Calcula el ciclo MAC actual
          ciclo_mac_actual <= k_pe + i_pe + j_pe;

          // Actualiza la salida del acumulador
          c[ciclo_actual] <= suma;
        end

      // Actualiza las salidas total y utiles
      if (sal_val)
        begin
          total <= ciclo_actual - k;
          utiles <= sum(Ks) / ciclos_flujo(N, Ks);
        end

      // Actualiza la latencia de cada PE
      if (!ent_val)
        begin
          for (int i = 2; i < N; i++)
            begin
              PE[i] <= k + i;
            end
        end

    end

endmodule
