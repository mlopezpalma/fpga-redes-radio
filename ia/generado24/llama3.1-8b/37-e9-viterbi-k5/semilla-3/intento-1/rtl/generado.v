// Módulo viterbi_k5
module viterbi_k5(
  input clk,
  input rst,
  input inicio,
  output val_ent,
  output [2:0] r0,
  output [2:0] r1,
  output fin,
  output val_sal,
  output bit_sal,
  output [7:0] pos_sal,
  output ocupado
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
  viterbi viterbi_inst(
    .clk(clk),
    .rst(rst),
    .inicio(inicio),
    .val_ent(val_ent_i),
    .r0(cola[0]),
    .r1(cola[K-2]),
    .fin(fin_i)
  );

  // Rastreo de la última posición a la 0 sin las K−1 colas
  reg [Q:0] estado_sal;
  always @(posedge clk) begin
    if (fin_i) begin
      estado_sal <= estado;
      fin <= 1'b1;
    end else begin
      estado_sal <= cola[0];
    end
  end

  // Asignación de los puertos
  assign val_ent = val_ent_i;
  assign r0 = cola[0][2:0];
  assign r1 = cola[K-2][2:0];
  assign fin = fin_i;
  assign val_sal = estado_sal[Q];
  assign bit_sal = estado_sal[Q-1];
  assign pos_sal = {estado_sal[Q-2], estado_sal[Q-3]};
  assign ocupado = 1'b1;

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

  // Calcula la dispersión (PEN + K·λmax)
  localparam PEN_DISPERSION = PEN + K*127;

  // Instancia de viterbi
  viterbi_inst(
    .clk(clk),
    .rst(rst),
    .inicio(inicio),
    .val_ent(val_ent_i),
    .r0(cola[0]),
    .r1(cola[K-2]),
    .fin(fin_i)
  );

endmodule

// Módulo viterbi_inst
module viterbi_inst(
  input clk,
  input rst,
  input inicio,
  output val_ent,
  output [2:0] r0,
  output [2:0] r1,
  output fin
);

  // Variables internas
  reg [K-1:0] cola[K-1:0];
  reg [Q:0] estado;
  reg val_ent_i, fin_i;

  // Asignación de los puertos
  assign val_ent = val_ent_i;
  assign r0 = cola[0][2:0];
  assign r1 = cola[K-2][2:0];
  assign fin = fin_i;

endmodule

// Modelo.py
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_37b", Path(__file__).resolve().parents[2] / "hdl" / "37b-viterbi" / "modelo.py")
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)

K, G0, G1, Q, W, A = 5, 0o23, 0o35, 3, 8, 8
LMAX = (1 << Q) - 1

def codifica(bits):
    return B.codifica(bits, K, G0, G1)

def viterbi(r0s, r1s):
    return B.viterbi(r0s, r1s, K, G0, G1, Q, W)
