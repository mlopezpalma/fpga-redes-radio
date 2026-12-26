module sistolico_ocup #(parameter N=4, parameter W=8, parameter ACC=24);
  input clk, rst;
  input ent_val, ent_pri, ent_ult;
  input [N*W-1:0] a_col;
  input [N*W-1:0] b_fila;
  output reg sal_val;
  output [N*N*ACC-1:0] c;
  output reg [31:0] total, utiles;

  // Parámetros
  parameter K = N - 1; // Latencia de los ciclos MAC

  // Variables internas
  reg [W-1:0] a [N*N-1:0];
  reg [W-1:0] b [N*N-1:0];
  reg [ACC-1:0] c_reg [N*N-1:0];
  reg [31:0] ciclo_actual;

  // Inicialización
  always @(posedge clk or posedge rst) begin
    if (rst) begin
      sal_val <= 0;
      total <= 0;
      utiles <= 0;
      ciclo_actual <= 0;
      for (int i = 0; i < N*N; i = i + 1) begin
        a[i] <= 0;
        b[i] <= 0;
        c_reg[i] <= 0;
      end
    end else if (ent_val) begin
      // Asignación de los valores A y B al array
      for (int i = 0; i < N*N; i = i + 1) begin
        a[i] <= a_col[(i/4)*8 + (i%4)];
        b[i] <= b_fila[(i/4)*8 + (i%4)];
      end
    end else if (sal_val) begin
      // Salida del valor C
      for (int i = 0; i < N*N; i = i + 1) begin
        c[N*N*ACC-1+ACC*i:ACC*i] <= c_reg[i];
      end
      // Actualización de la latencia total y utiles
      ciclo_actual <= ciclo_actual + K + 2*N;
      if (i == N*N - 1 && ent_ult) begin
        total <= ciclo_actual;
        utiles <= K * N;
      end
    end else begin
      // Procesamiento de los elementos del array
      for (int i = 0; i < N*N-1; i = i + 1) begin
        c_reg[i+1] <= c_reg[i] + a[i] * b[i];
      end
      if (ciclo_actual == K + 2*N - 1 && ent_pri) begin
        sal_val <= 1;
      end else begin
        sal_val <= 0;
      end
    end
  end

endmodule
