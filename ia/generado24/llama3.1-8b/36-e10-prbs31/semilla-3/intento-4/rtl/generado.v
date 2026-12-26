module prbs31(
  input clk,
  input rst,
  output logic gen_en,
  output logic inyecta,
  output [15:0] gen,
  output logic chk_val,
  output [15:0] chk,
  output [15:0] err_pal,
  output [31:0] errores
);

  // Instancia del módulo prbs de 36c con N = 31, T = 28 y W = 16
  prbs #(
    .N(31),
    .T(28),
    .W(16)
  ) u_prbs (
    .clk(clk),
    .rst(rst),
    .gen_en(gen_en),
    .inyecta(inyecta),
    .gen(gen),
    .chk(chk),
    .err_pal(err_pal),
    .errores(errores)
  );

endmodule

// Módulo prbs con N, T y W como parámetros
module prbs #(
  parameter N = 31,
  parameter T = 28,
  parameter W = 16
) (
  input clk,
  input rst,
  output logic gen_en,
  output logic inyecta,
  output [W-1:0] gen,
  output logic chk_val,
  output [W-1:0] chk,
  output [N-1:0] err_pal,
  output [T-1:0] errores
);

  // Implementación del algoritmo PRBS
  logic [T-1:0] estado;
  logic [W-1:0] salida;

  always_ff @(posedge clk) begin
    if (rst) begin
      estado <= 0;
      gen_en <= 1'b0;
      inyecta <= 1'b0;
    end else begin
      // Actualiza el estado y la salida
      estado <= {estado[N-2:0], estado[T-1]};
      salida <= {salida[W-2:0], estado[0]};

      // Inyecta errores si es necesario
      if (inyecta && estado[T-1]) begin
        err_pal <= {err_pal[N-2:0], 1'b1};
        errores <= errores + 1;
      end

      // Actualiza el generador y el valor de check
      gen_en <= 1'b1;
      chk_val <= ~salida[W-1];
      chk <= salida;
    end
  end

endmodule
