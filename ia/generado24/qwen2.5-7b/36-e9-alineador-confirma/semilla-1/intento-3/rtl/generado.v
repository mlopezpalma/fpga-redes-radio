module alineador_confirma
    (
        input wire clk,
        input wire rst,
        input wire ent_val,
        input wire [9:0] ent,
        output reg [9:0] sal,
        output reg coma,
        output reg bloqueado,
        output reg [3:0] desfase
    );

    localparam COMAS = 2'b11;
    reg [9:0] prev;
    reg pend, pend_val, bloq;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            prev <= 10'd0;
            desfase <= 4'd0;
            bloq <= 0;
            pend <= 4'd0;
            pend_val <= 0;
            sal <= 10'd0;
            coma <= 0;
        end else if (ent_val) begin
            reg [3:0] h;

            // Buscar desfase con comas válidas
            for (int i = 0; i < 10; i = i + 1) begin
                if ((candidato(prev, ent, i) >> 3) == COMAS) begin
                    h = i;
                end
            end

            // Determinar si se cambia el desfase
            if (h != 4'd0) begin
                if (!bloq || desfase == h) begin
                    desfase <= h;
                    bloq <= 1;
                    pend_val <= 0;
                end else if (pend_val && pend == h) begin
                    desfase <= h;
                    pend_val <= 0;
                end else begin
                    pend <= h;
                    pend_val <= 1;
                end
            end

            // Calcular el salido y la coma
            sal <= candidato(prev, ent, desfase);
            coma <= (h != 4'd0);
        end
    end

    function [9:0] candidato(input [9:0] prev, input [9:0] ent, input [3:0] d);
        reg [9:0] result;

        case(d)
            4'b0000: result = {ent[8:0], 1'b0};
            4'b0001: result = {prev[8:0], ent[9]};
            4'b0010: result = {prev[7:0], ent[9:1]};
            4'b0011: result = {prev[6:0], ent[9:2]};
            4'b0100: result = {prev[5:0], ent[9:3]};
            4'b0101: result = {prev[4:0], ent[9:4]};
            4'b0110: result = {prev[3:0], ent[9:5]};
            4'b0111: result = {prev[2:0], ent[9:6]};
            4'b1000: result = {prev[1:0], ent[9:7]};
            4'b1001: result = {prev[0], ent[9:8]};
            default: result = prev;
        endcase

        return result;
    endfunction

endmodule
