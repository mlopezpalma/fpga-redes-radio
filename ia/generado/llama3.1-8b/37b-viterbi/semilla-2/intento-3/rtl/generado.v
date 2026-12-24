module viterbi(
    input  wire clk,
    input  wire rst_n,

    // Entradas de datos
    input  wire [Q-1:0] soft_data_in,

    // Salidas del estado anterior
    output reg [(K-2):0] state_prev,

    // Salidas del ACS
    output reg [W-1:0] metrics,

    // Salida del vencedor en cada ciclo
    output wire p0_win,

    // Entrada de datos de decisión
    input  wire [A-1:0] decision_data,

    // Salida del estado actual
    output [(K-2):0] state_curr,

    // Salidas finales (una por símbolo)
    output reg [Q-1:0] hard_out,
    output reg [Q-1:0] p0_state
);

// Parámetros
parameter Q = 4; // Bits de los símbolos blandos
parameter K = 7; // Tamaño del estado (K-1 últimos bits con el más reciente arriba)
parameter A = 6; // Bits de la decisión
parameter W = 8; // Bits de las métricas

// Generadores 171 y 133 octal
reg [(K-2):0] gen_171;
reg [(K-2):0] gen_133;

// Estado actual
reg [(K-2):0] state;

initial begin
    for (int i = K-1; i >= 1; i--) begin
        state[i] = 1'b0;
    end
end

always @(posedge clk) begin
    if (~rst_n) begin
        // Reinicio
        gen_171 <= {K{1'b0}};
        gen_133 <= {K{1'b0}};
        state <= {K-1{1'b0}};
    end else begin
        // Procesamiento de datos
        soft_data_in <= soft_data_in;
        p0_state <= p0_state;

        // Generadores 171 y 133 octal
        gen_171 <= {gen_171[1], (soft_data_in & gen_171[K-2])};
        gen_133 <= {gen_133[1], (soft_data_in & gen_133[K-2])};

        // Estado actual
        state <= {state_prev, soft_data_in};
    end
end

// ACS en paralelo con métricas de W bits y comparación módulo 2^W
reg [(K-2):0] acs_metrics [63:0];
wire [(K-2):0] winner;
reg [(K-2):0] max_winner;

always @(posedge clk) begin
    if (~rst_n) begin
        // Reinicio
        for (int i = 0; i < 64; i++) begin
            acs_metrics[i] <= {K{1'b0}};
        end
    end else begin
        // Procesamiento de datos
        for (int i = 0; i < 64; i++) begin
            acs_metrics[i] <= {acs_metrics[i][1], ((state & acs_metrics[i][K-2]) == gen_171)};
        end

        // Comparación módulo 2^W para determinar el ganador en cada ciclo
        max_winner <= {K-1{1'b0}};
        for (int i = 0; i < 64; i++) begin
            if ((acs_metrics[i] > max_winner) && (state_prev != {K-1{1'b0}})) begin
                max_winner <= acs_metrics[i];
            end
        end

        // Determinación del vencedor en cada ciclo
        p0_win <= ((max_winner == gen_133) && (state_prev != {K-1{1'b0}}));
    end
end

// BRAM de 2^A × 64 con lectura síncrona para almacenar las decisiones
reg [(Q-1):0] bram_data [63:0];

always @(posedge clk) begin
    if (~rst_n) begin
        // Reinicio
        for (int i = 0; i < 64; i++) begin
            bram_data[i] <= {Q{1'b0}};
        end
    end else begin
        // Procesamiento de datos
        for (int i = 0; i < 64; i++) begin
            if ((i == decision_data) && (~rst_n)) begin
                bram_data[i] <= soft_data_in;
            end
        end
    end
end

// Rastreo desde el estado 0 con un bit por ciclo, de la última posición a la 0, sin las K-1 colas
reg [(Q-1):0] hard_out_reg;
always @(posedge clk) begin
    if (~rst_n) begin
        // Reinicio
        for (int i = Q-1; i >= 0; i--) begin
            hard_out_reg[i] <= 1'b0;
        end
    end else begin
        // Procesamiento de datos
        for (int i = Q-1; i >= 0; i--) begin
            if ((state == {K-2{1'b0}}) && (bram_data[decision_data] != {Q{1'b0}})) begin
                hard_out_reg[i] <= bram_data[decision_data][i];
            end else if (hard_out_reg[i+1] != 1'b0) begin
                hard_out_reg[i] <= hard_out_reg[i+1];
            end
        end

        // Salida final
        hard_out <= hard_out_reg;
    end
end

// Estado actual en cada ciclo
assign state_curr = state;

// Métricas de los ACS en cada ciclo
assign metrics = max_winner;

endmodule
