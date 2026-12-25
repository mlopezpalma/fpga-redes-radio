module viterbi_k5 import B::*; #(
  parameter integer K=5,
  parameter integer G0=23,
  parameter integer G1=35,
  parameter integer Q=3,
  parameter integer W=8,
  parameter integer A=8,
  localparam integer PEN=(K-1)*2*(2**Q-1)+1
) (
  input wire clk, rst,
  input wire inicio,
  input wire val_ent,
  input wire [2:0] r0, r1,
  output reg fin,
  output reg val_sal,
  output reg bit_sal,
  output reg [7:0] pos_sal,
  output reg ocupado
);
  localparam integer LMAX = (1 << Q) - 1;
  
  wire [PEN-1:0] d, d_next;
  wire [K-1:0] next_state;
  wire [K-1:0] metrica_min, metrica_min_next;
  reg [7:0] pos_actual;
  integer i;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      fin <= 0;
      val_sal <= 0;
      bit_sal <= 0;
      pos_sal <= 8'b0;
      ocupado <= 0;
      d <= 0;
      metrica_min <= 0;
      next_state <= 0;
      pos_actual <= 0;
    end else if (val_ent) begin
      // Codificación y métricas
      d <= {PEN{1'b0}};
      for (i = 0; i < K; i = i + 1) begin
        d[i*2+1:2*i] = codifica({r0, r1}, i);
      end

      // Rastreo Viterbi
      metrica_min_next <= 0;
      for (i = 0; i < K; i = i + 1) begin
        if (metrica_min[i] > d[2*i+1:2*i]) begin
          metrica_min_next[i] <= d[2*i+1:2*i];
          next_state[i] <= i;
        end else begin
          metrica_min_next[i] <= metrica_min[i];
          next_state[i] <= next_state[i];
        end
      end

      // Actualización de métricas y posiciones
      for (i = 0; i < K; i = i + 1) begin
        metrica_min[i] <= metrica_min_next[i];
      end

      if (inicio) begin
        fin <= 0;
        val_sal <= 0;
        bit_sal <= 0;
        pos_sal <= 8'b0;
        ocupado <= 0;
        pos_actual <= 0;
      end else begin
        fin <= (pos_actual == K-1);
        if (!fin) begin
          val_sal <= 1;
          bit_sal <= metrica_min[pos_actual] < LMAX ? d[2*pos_actual+1:2*pos_actual][Q-1] : 0;
          pos_sal <= {8{next_state[pos_actual]}};
          ocupado <= 1;
        end else begin
          val_sal <= 0;
          bit_sal <= metrica_min[K-1] < LMAX ? d[2*(K-1)+1:2*(K-1)][Q-1] : 0;
          pos_sal <= {8{K-1}};
          ocupado <= 1;
        end
        pos_actual <= pos_actual + 1;
      end
    end
  end

endmodule
