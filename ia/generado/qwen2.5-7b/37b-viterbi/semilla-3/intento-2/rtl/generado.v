module viterbi #(
    parameter Q = 32,
    parameter W = 64,
    parameter A = 7,
    parameter K = 7
) (
    input wire clk,
    input wire reset_n,
    input wire [Q-1:0] soft_input,
    output reg [K-1:0] state,
    output reg [A-1:0] trace_back,
    output reg [W-1:0] metrics [2**K-1:0]
);

// Parámetros del Viterbi
localparam int G1 = 171;
localparam int G2 = 133;

// Estados y métricas
reg [K-1:0] states [2**A-1:0];
wire [W-1:0] metric_diff [2**K-1:0];

// Rastreo de estados
reg [K-1:0] prev_state [2**A-1:0];
reg [63:0] trace_back_data;

// Función de métrica
function [W-1:0] lambda;
    input [Q-1:0] r;
    input [K-1:0] c;
    begin
        if (c == 0) metric_diff[c][r[Q-2:0]] <= r[Q-1];
        else metric_diff[c][r[Q-2:0]] <= {1'b0, ~r[Q-1]};
        lambda = {W{1'b0}};
        for (int i = 0; i < K; i++) begin
            int diff = $signed(metric_diff[i]);
            if (diff == 0) lambda += 2**i;
            else if (diff > 0) lambda -= 2**i;
        end
    end
endfunction

// ACS
genvar i, j;
generate
    for (i = 0; i < 2**A; i++) begin : acs_gen
        always @(posedge clk or negedge reset_n) begin
            if (!reset_n) states[i] <= K'b0;
            else if (soft_input != '0) begin
                reg [W-1:0] new_metric[K-1:0];
                for (j = 0; j < K; j++) begin : acs_loop
                    int c = {states[i][K-2:0], states[i][K-1]};
                    new_metric[j] <= lambda(soft_input, c) + metrics[states[i]][j];
                end
                for (int k = 0; k < K; k++) begin
                    if (new_metric[k] > metrics[i*64+k]) begin
                        metrics[i*64+k] <= new_metric[k];
                        prev_state[i*64+k] <= states[i];
                    end
                end
            end
        end
    end
endgenerate

// Inicio del Viterbi
initial begin
    for (int i = 0; i < 2**A; i++) begin
        states[i][K-1:0] = {K{1'b0}};
    end
    state <= K'b0;
    for (int i = 0; i < 64; i++) metrics[0][i] <= '0;
end

// Decisión final y rastreo
always @(posedge clk or negedge reset_n) begin
    if (!reset_n) begin
        state <= K'b0;
        trace_back <= A'b0;
    end else begin
        state <= prev_state[64*state];
        for (int i = 0; i < A; i++) begin
            int index = {A{1'b0}} + state;
            trace_back[i] <= states[index][K-1-i];
            if (reset_n) $display("Cycle %d: State %b, Trace back %b", $time/10, state, trace_back);
        end
    end
end

// BRAM para rastreo
always @(posedge clk or negedge reset_n) begin
    if (!reset_n) begin
        for (int i = 0; i < 2**A*64; i++) begin
            trace_back_data[i/64][i%64] <= '0;
        end
    end else begin
        for (int i = 0; i < A; i++) begin
            int index = {A{1'b0}} + state;
            trace_back_data[index*64+i] <= states[index][K-1-i];
        end
    end
end

// Fin del módulo
endmodule
