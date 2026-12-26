// Módulo viterbi_k5
module viterbi_k5(
  input clk,
  input rst,
  input inicio,
  output reg val_ent,
  output wire [2:0] r0,
  output wire [2:0] r1,
  output reg fin,
  output reg val_sal,
  output reg bit_sal,
  output reg [7:0] pos_sal,
  output reg ocupado
);

  // Parámetros
  localparam K = 5;
  localparam G0 = 23;
  localparam G1 = 35;
  localparam Q = 3;
  localparam W = 8;

  // Variables internas
  reg [K-1:0] cola[K-1:0];
  reg [Q:0] estado;
  reg val_ent_i, fin_i;

  // Calcula PEN
  localparam PEN = (K-1)*2*(1<<Q) + 1;

  // Instancia de viterbi
  wire clk_viterbi, rst_viterbi, inicio_viterbi;
  assign clk_viterbi = clk;
  assign rst_viterbi = rst;
  assign inicio_viterbi = inicio;

  viterbi viterbi_inst(
    .clk(clk_viterbi),
    .rst(rst_viterbi),
    .inicio(inicio_viterbi),
    .val_ent(val_ent_i),
    .r0(cola[0][2:0]),
    .r1(cola[K-2][2:0]),
    .fin(fin_i)
  );

  // Rastreo de la última posición a la 0 sin las K−1 colas
  always @(posedge clk) begin
    if (fin_i) begin
      val_sal <= estado;
      bit_sal <= estado[Q-1];
      pos_sal <= {estado[Q-2], estado[Q-3]};
      ocupado <= 1'b1;
      fin <= 1'b1;
    end else begin
      val_ent <= val_ent_i;
      r0 <= cola[0][2:0];
      r1 <= cola[K-2][2:0];
      ocupado <= 1'b0;
    end
  end

endmodule

// Módulo viterbi
module viterbi(
  input clk,
  input rst,
  input inicio,
  output val_ent,
  output [2:0] r0,
  output [2:0] r1,
  output fin
);

  // Parámetros
  localparam K = 5;
  localparam G0 = 23;
  localparam G1 = 35;
  localparam Q = 3;
  localparam W = 8;

  // Variables internas
  reg [K-1:0] cola[K-1:0];
  reg [Q:0] estado;
  reg val_ent_i, fin_i;

  always @(posedge clk) begin
    if (rst) begin
      for (int i = K-1; i >= 0; i--) begin
        cola[i] <= {i{1'b0}};
      end
      estado <= {Q{1'b0}};
      val_ent_i <= 1'b0;
      fin_i <= 1'b0;
    end else if (inicio) begin
      for (int i = K-1; i >= 0; i--) begin
        cola[i] <= {i{1'b0}};
      end
      estado <= {Q{1'b0}};
      val_ent_i <= 1'b0;
      fin_i <= 1'b0;
    end else begin
      // Procesamiento del viterbi
      for (int i = K-2; i >= 0; i--) begin
        cola[i+1] <= cola[i];
      end
      estado <= {cola[0][Q], cola[0][Q-1], cola[0][Q-2]};
      val_ent_i <= 1'b1;
    end

    // Fin de la trama
    if (cola[0][Q-1] == 1'b1) begin
      fin_i <= 1'b1;
    end else begin
      fin_i <= 1'b0;
    end

  end

endmodule
