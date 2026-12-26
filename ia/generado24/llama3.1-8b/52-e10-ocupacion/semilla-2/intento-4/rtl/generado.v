module sistolico_ocup #(
  parameter N = 4,
  parameter W = 8,
  parameter ACC = 24
) (
  input clk,
  input rst,
  input ent_val,
  input ent_pri, // Señal conectada a la entrada 'ent_pri'
  input [N*W-1:0] a_col,
  input [N*W-1:0] b_fila,
  output reg sal_val,
  output reg [N*N*ACC-1:0] c,
  output reg [31:0] total,
  output reg [31:0] utiles
);

reg [$clog2(N)-1:0] k;
reg [$clog2(N)-1:0] i_pe;
reg [$clog2(N)-1:0] j_pe;

reg [N*W-1:0] producto_pe;

reg [$clog2(ACC)-1:0] suma;
reg [$clog2(N*N)-1:0] ciclo_actual;
reg [$clog2(N*N)-1:0] ciclo_mac_actual;

integer i, j, k_pe;

always @(posedge clk)
  if (rst)
    begin
      sal_val <= 0;
      c <= 0;
      total <= 0;
      utiles <= 0;
      k <= 0;
      i_pe <= 0;
      j_pe <= 0;
      producto_pe <= 0;
      suma <= 0;
      ciclo_actual <= 0;
      ciclo_mac_actual <= 0;
    end

  else
    begin
      // Calcula la latencia de cada PE
      if (ent_val)
        begin
          k_pe = i_pe + j_pe;

          // Calcula el producto en cada PE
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
          ciclo_actual <= ciclo_mac_actual;
        end

      // Actualiza las salidas total y utiles
      if (sal_val)
        begin
          total <= ciclo_actual - k;
          utiles <= 0; // falta implementar esta parte
        end
    end

endmodule
