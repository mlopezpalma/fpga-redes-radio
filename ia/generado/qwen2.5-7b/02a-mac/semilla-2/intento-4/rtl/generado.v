module mac #(parameter WA=16, WB=16, WACC=40) (input clk, input rst, input en, input clr, input [WA-1:0] a, input [WB-1:0] b, output reg signed [WACC-1:0] acc, output reg val);
    reg signed [2*WA-1:0] prod;
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            acc <= 0;
            val <= 0;
            prod <= 0;
        end else begin
            if (en) begin
                prod <= a * b;
                if (!clr)
                    acc <= prod; // Si clr es alto, carga el producto en acc
                else
                    acc <= acc + prod; // Si clr es bajo, suma el producto al acumulador
                val <= en & !clr; // Val es 1 si en y clr son ambos bajos
            end
        end
    end
endmodule
