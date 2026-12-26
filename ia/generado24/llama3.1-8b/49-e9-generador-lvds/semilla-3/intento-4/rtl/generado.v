module generador_lvds(
  input clk,
  input rst,
  input [1:0] modo2r,
  input signed [11:0] i0,
  input signed [11:0] q0,
  input signed [11:0] i1,
  input signed [11:0] q1,
  output reg toma,
  output reg [5:0] d_r,
  output reg [5:0] d_f,
  output reg fr_r,
  output reg fr_f
);

  // Registros para almacenar las muestras
  reg signed [11:0] muestras_i[2];
  reg signed [11:0] muestras_q[2];

  // Muestreo de las entradas
  always @(posedge clk)
    if (rst) begin
      toma <= 1'b0;
      d_r <= 6'd0;
      d_f <= 6'd0;
      fr_r <= 1'b0;
      fr_f <= 1'b0;
      muestras_i[2] <= i0;
      muestras_q[2] <= q0;
    end else begin
      // Cambiar de muestra en cada ciclo
      toma <= ~toma;

      case (modo2r)
        2'b00: begin
          d_r <= {i1[11], q1[11], i0[11], q0[11]};
          d_f <= {~i1[10], ~q1[10], ~i0[10], ~q0[10]};
          fr_r <= i1[9];
          fr_f <= ~i1[8];
        end
        2'b01: begin
          // Modo 2R2T
          d_r <= {i0[11], q0[11], i1[11], q1[11]};
          d_f <= {~i0[10], ~q0[10], ~i1[10], ~q1[10]};
          fr_r <= i0[9];
          fr_f <= ~i0[8];
        end
        default: begin
          d_r <= 6'd0;
          d_f <= 6'd0;
          fr_r <= 1'b0;
          fr_f <= 1'b0;
        end
      endcase

      // Almacenar las muestras para la siguiente iteración
      muestras_i[2] <= i1;
      muestras_q[2] <= q1;
      muestras_i[1] <= muestras_i[0];
      muestras_q[1] <= muestras_q[0];
      muestras_i[0] <= i0;
      muestras_q[0] <= q0;
    end
endmodule
