module prbs31_env #(
  parameter integer N = 31,
  parameter integer T = 28,
  parameter integer W = 16
) (
  input wire clk,
  input wire rst,
  input wire gen_en,
  input wire inyecta,
  output reg [15:0] gen,
  input wire chk_val,
  input wire [15:0] chk,
  output reg [15:0] err_pal,
  output reg [31:0] errores
);

  import modelo_36c::*;

  reg [N-1:0] state;
  reg [W-1:0] counter;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      state <= 4'b0; // Inicializar estado con ceros
      counter <= 0;
      errores <= 0;
    end else if (gen_en) begin
      state <= gen_prbs36c(state, N, T);
      counter <= counter + 1;
      if (counter == 2000) begin
        if (chk_val && comprueba(chk)) begin
          err_pal <= 0;
        end else if (injecta) begin
          err_pal <= gen_prbs36c(state, N, T);
        end
        counter <= 0;
      end
    end
  end

  always @(posedge clk or posedge rst) begin
    if (rst || gen_en && counter == 2000) begin
      gen <= state[N-1:N-W];
    end
  end

endmodule
