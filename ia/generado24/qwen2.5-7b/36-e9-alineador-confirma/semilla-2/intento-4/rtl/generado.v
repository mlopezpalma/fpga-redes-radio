module alineador_confirma (
    input wire clk,
    input wire rst,
    input wire ent_val,
    input wire [9:0] ent,
    output reg [9:0] sal,
    output reg coma,
    output reg bloqueado,
    output reg [3:0] desfase
);

localparam COMAS[1:2] = {2'b0011111, 2'b1100000};
reg [9:0] prev;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        prev <= 10'b0;
        desfase <= 4'd0;
        bloqueado <= 1'b0;
        pend <= 4'd0;
        pend_val <= 1'b0;
    end else begin
        if (ent_val) begin
            reg [9:0] h[9:0];
            for (integer i = 0; i < 10; i = i + 1) begin
                if ((candidato(prev, ent, i) >> 3) == COMAS[i]) begin
                    h[i] = 1'b1;
                end else begin
                    h[i] = 1'b0;
                end
            end

            if (h[desfase] && !bloqueado || (!pend_val && h[desfase])) begin
                desfase <= desfase;
                pend <= desfase;
                pend_val <= 1'b1;
            end else if (h[pend] && pend_val) begin
                desfase <= pend;
                pend_val <= 0;
            end else if (!pend_val && h[pend]) begin
                pend <= desfase;
                pend_val <= 1'b1;
            end

            if (h[desfase]) begin
                if (!bloqueado || desfase == pend) begin
                    bloqueado <= 1'b1;
                end else begin
                    bloqueado <= 0;
                end
            end

            sal <= candidato(prev, ent, desfase);
            coma <= |h;
        end
    end
end

function [9:0] candidato(input [9:0] prev, input [9:0] ent, input [3:0] desfase);
    reg [9:0] res;

    case (desfase)
        4'd0: res = {prev[8], prev[7:0], ent[8], ent[7:1]};
        4'd1: res = {ent[8], prev[8:1], ent[7], ent[6:2]};
        4'd2: res = {ent[8:1], prev[8:2], ent[7:3], ent[6]};
        4'd3: res = {ent[8:2], prev[8:3], ent[7:4], ent[6:1]};
        4'd4: res = {ent[8:3], prev[8:4], ent[7:5], ent[6:2]};
        4'd5: res = {ent[8:4], prev[8:5], ent[7:6], ent[6:3]};
        4'd6: res = {ent[8:5], prev[8:6], ent[7:7], ent[6:4]};
        4'd7: res = {ent[8:6], prev[8:7], ent[7:8], ent[6:5]};
        4'd8: res = {ent[8:7], prev[8:8], ent[7:9], ent[6:6]};
        4'd9: res = {ent[8:8], prev[8:9], ent[7:10], ent[6:7]};
    endcase

    return res;
endfunction

endmodule
