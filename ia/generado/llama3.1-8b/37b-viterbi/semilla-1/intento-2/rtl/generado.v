// Módulo Viterbi
module viterbi(
  input wire clk,
  input wire rst_n,

  // Entradas
  input wire [Q-1:0] r_in, // Símbolo bruto de Q bits
  input wire [K-1:0] p_in, // Paridad de K bits

  // Salidas
  output reg [W-1:0] metrica_out, // Métrica de W bits para el símbolo actual
  output reg [A-1:0] decision_out, // Decisión del símbolo actual en una BRAM de 2^A × 64

  // Entrada y salida de la BRAM
  input wire clk_bram,
  input wire rst_n_bram,

  output reg [W-1:0] metrica_in,
  output reg [K-1:0] estado_out,

  // Salida del rastreo
  output reg [A-1:0] track_out
);

// Parámetros de configuración
parameter K = 7; // Número de bits de paridad
parameter Q = 3; // Número de bits de símbolo bruto (pensado para 1/2)
parameter W = 8; // Ancho de la métrica
parameter A = 6; // Ancho de la BRAM

// Generadores polinomiales
parameter gen_pol_1 = 171;
parameter gen_pol_2 = 133;

// Registros del estado actual y anterior
reg [K-1:0] estado_actual;
reg [K-1:0] estado_anterior;

// Métricas de los símbolos blandos
reg [W-1:0] metrica_symb[0:63];

// Máquina de estados del Viterbi
always @ (posedge clk) begin
  if (!rst_n) begin
    // Inicialización en reset
    estado_actual <= {K{1'b0}};
    for (int i = 0; i < 64; i++) begin
      metrica_symb[i] <= {W{1'b0}};
    end
  end else if (p_in != {K{1'b0}}) begin
    // Cálculo de la métrica para el símbolo actual
    for (int i = 0; i < 64; i++) begin
      metrica_symb[i] <= (|metrica_symb[i][W-1:0] - ({Q{1'b0}} << (i * Q))) + |(r_in >> (i * Q));
    end

    // Actualización del estado actual y anterior
    estado_anterior <= estado_actual;
    estado_actual <= {p_in[K-2:0], p_in[7]};
  end else begin
    // No hay cambio en el estado ni en la métrica
  end
end

// Comparación de las métricas para decidir el ganador
always @ (posedge clk) begin
  if (!rst_n) begin
    metrica_out <= {W{1'b0}};
    decision_out <= {A{1'b0}};
  end else if (metrica_symb[63] != {W{1'b0}}) begin
    // Buscar el ganador con la mayor métrica
    for (int i = 0; i < 64; i++) begin
      if ((metrica_symb[i][W-1:0] > metrica_out[W-1:0]) || (!metrica_out[W-1:0] && metrica_symb[i][W-1:0])) begin
        metrica_out <= metrica_symb[i];
        decision_out <= i;
      end else if ((metrica_symb[i][W-1:0] == metrica_out[W-1:0]) && (i < decision_out)) begin
        // Si empatan, el ganador es el que tiene la menor paridad en el estado actual
        if ({K{1'b0}}[p_in[K-2:0]] < {K{1'b0}}[estado_anterior]) begin
          metrica_out <= metrica_symb[i];
          decision_out <= i;
        end
      end
    end
  end else begin
    // No hay ganador
  end
end

// Rastreo del estado actual al final
always @ (posedge clk) begin
  if (!rst_n || p_in != {K{1'b0}}) begin
    track_out <= decision_out;
  end else begin
    track_out <= 0;
  end
end

// Entrada y salida de la BRAM
reg [W-1:0] metrica_bram[0:63];
reg [A-1:0] decision_bram[0:63];

always @ (posedge clk_bram) begin
  if (!rst_n_bram) begin
    for (int i = 0; i < 64; i++) begin
      metrica_bram[i] <= {W{1'b0}};
      decision_bram[i] <= {A{1'b0}};
    end
  end else begin
    // Actualizar la BRAM con las métricas y decisiones actuales
    for (int i = 0; i < 64; i++) begin
      metrica_bram[i] <= metrica_symb[i];
      decision_bram[i] <= i;
    end
  end
end

// Salidas de la BRAM
always @ (posedge clk) begin
  if (!rst_n || p_in != {K{1'b0}}) begin
    // Leer las métricas y decisiones actuales de la BRAM
    metrica_out <= metrica_bram[decision_out];
    estado_out <= decision_bram[decision_out][A-2:0];
  end else begin
    metrica_out <= {W{1'b0}};
    estado_out <= {K{1'b0}};
  end
end

// Rastreo del estado actual al final de la BRAM
always @ (posedge clk) begin
  if (!rst_n || p_in != {K{1'b0}}) begin
    track_out <= decision_bram[decision_out];
  end else begin
    track_out <= 0;
  end
end

endmodule
