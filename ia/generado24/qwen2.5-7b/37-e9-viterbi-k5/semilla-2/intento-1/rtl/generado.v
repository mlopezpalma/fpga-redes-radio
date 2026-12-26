module viterbi_k5 (
    input clk,
    input rst,
    input inicio,
    input val_ent,
    input [2:0] r0,
    input [2:0] r1,
    output fin,
    output val_sal,
    output bit bit_sal,
    output [7:0] pos_sal,
    output ocupado
);
localparam K = 5;
localparam G0 = 23;
localparam G1 = 35;
localparam Q = 3;
localparam W = 8;
localparam PEN = (K-1)*2*(2**Q)-1;

localparam LMAX = 7;
localparam A = 8;

wire [PEN+K*LMAX-1:0] metrics;
wire [K-1:0] states;
reg [LMAX-1:0] bit_path[PEN];
reg [PEN-1:0] next_state[PEN];

assign fin = val_sal & inicio;
assign val_sal = 1'b0;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        states <= '0;
        for (integer i = 0; i < PEN; i = i + 1)
            bit_path[i] <= '0;
    end else if (val_ent & inicio) begin
        for (integer i = 0; i < K; i = i + 1) begin
            states[i] <= B(r0, G0);
            states[K+i] <= B(r1, G1);
        end
        for (integer i = 0; i < PEN; i = i + 1)
            bit_path[i] <= states[i];
    end else if (~inicio) begin
        reg [K-1:0] min_index;
        integer min_metric;
        assign {min_metric, min_index} = B.viterbi(bit_path, states, K, G0, G1, Q, W);
        for (integer i = 0; i < PEN; i = i + 1)
            bit_path[i] <= next_state[i];
        pos_sal <= min_index;
        bit_sal <= bit_path[min_index][LMAX-1:0];
        val_sal <= 1'b1;
    end
end

function [K-1:0] B(input [2:0] r, input G);
    // Implementación simplificada para fines de ejemplo
    return (r + G) % 8;
endfunction

function [PEN+K*LMAX-1:0] viterbi(input bit_path[PEN], input states[K-1:0], input K, input G0, input G1, input Q, input W);
    // Implementación simplificada para fines de ejemplo
    return '0;
endfunction

endmodule
