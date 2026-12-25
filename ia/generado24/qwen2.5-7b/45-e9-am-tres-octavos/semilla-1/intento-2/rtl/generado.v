module am_tres_octavos #(
    parameter W=16,
    parameter K=10,
    parameter F=8
) (
    input clk, rst,
    input val_ent,
    input signed [W-1:0] i_ent,
    input signed [W-1:0] q_ent,
    output reg val_sal,
    output reg [W+1:0] env_sal,
    output reg signed [W+3:0] audio
);
    localparam COTA = (1 + (3 / 8) ** 2) ** 0.5;
    localparam COTA_INF = (1 + 3 / 8) / 2 ** 0.5;

    wire [W-1:0] ai = i_ent >= 0 ? i_ent : -i_ent;
    wire [W-1:0] aq = q_ent >= 0 ? q_ent : -q_ent;
    reg [W+3:0] v;
    reg signed [W+3:0] audio_reg;
    reg [W+1:0] e, e1;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            val_sal <= 0;
            env_sal <= 0;
            audio <= 0;
            v <= 0;
            e1 <= 0;
        end else if (val_ent) begin
            ai <= i_ent >= 0 ? i_ent : -i_ent;
            aq <= q_ent >= 0 ? q_ent : -q_ent;
            e = max(ai, aq) + ((3 * min(ai, aq)) >> 3);
            audio_reg <= {v[W+2:W], v};
            val_sal <= 1;
            env_sal <= e;
            v <= v - (v >> K) + ((e - e1) << F);
            e1 <= e;
        end else begin
            val_sal <= 0;
        end
    end

    function [W-1:0] max;
        input [W-1:0] a, b;
        assign max = a > b ? a : b;
    endfunction

    function [W-1:0] min;
        input [W-1:0] a, b;
        assign min = a < b ? a : b;
    endfunction
endmodule
