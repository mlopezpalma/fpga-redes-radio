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

localparam COMAS = 2'b11, 2'b1011111, 2'b1100000;

reg [9:0] prev;
reg [3:0] h;
reg [3:0] pend, pend_val;
reg [3:0] desfase_reg;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        prev <= 10'b0;
        desfase_reg <= 4'd0;
        pend <= 4'd0;
        pend_val <= 1'b0;
        bloqueado <= 1'b0;
    end else begin
        if (ent_val) begin
            h = {3{2'b0}};
            for (integer i = 0; i < 10; i = i + 1) begin
                if ((candidato(prev, ent, i) >> 3) inside COMAS) begin
                    h[i] = 1;
                end
            end
            
            if (h[desfase_reg]) begin
                desfase_reg <= desfase_reg;
                pend_val <= 0;
            end else if ({h} == {4{2'b0}}) begin
                if (pend_val && (desfase_reg == pend)) begin
                    desfase_reg <= desfase_reg;
                    pend_val <= 0;
                end else if (pend_val && (desfase_reg != pend)) begin
                    pend <= desfase_reg;
                    pend_val <= 1;
                end else if (~pend_val) begin
                    desfase_reg <= {h};
                    pend <= 4'd0;
                    pend_val <= 0;
                end
            end
            
            if (h[desfase_reg]) begin
                bloqueado <= 1'b1;
            end else begin
                bloqueado <= 1'b0;
            end
            
            if ({h} == {4{2'b1}}) begin
                sal <= ent;
                coma <= 1'b1;
            end else begin
                sal <= prev;
                coma <= 1'b0;
            end
            
            prev <= ent;
        end
    end
end

function [9:0] candidato(input [9:0] prev, input [9:0] ent, input [3:0] desfase);
    reg [9:0] result;
    case (desfase)
        4'd0: result = {ent[8:0], 1'b0};
        4'd1: result = {1'b0, ent[9:1]};
        4'd2: result = {ent[7:0], 2'b00, ent[9:8]};
        4'd3: result = {ent[6:0], 3'b000, ent[9:7]};
        4'd4: result = {ent[5:0], 4'b0000, ent[9:6]};
        4'd5: result = {ent[4:0], 5'b00000, ent[9:5]};
        4'd6: result = {ent[3:0], 6'b000000, ent[9:4]};
        4'd7: result = {ent[2:0], 7'b0000000, ent[9:3]};
        4'd8: result = {ent[1:0], 8'b00000000, ent[9:2]};
        4'd9: result = {ent[0], 9'b000000000, ent[9]};
    endcase
    return result;
endfunction

endmodule
