module mac #(parameter WA=18, parameter WB=18, parameter WACC=48) (input clk, input rst, input en, input clr, input signed [WA-1:0] a, input signed [WB-1:0] b, output reg signed [WACC-1:0] acc, output reg val);
    reg signed [WA+WB-1:0] prod;
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            acc <= 0;
            val <= 0;
        end else begin
            if (en) begin
                if (clr) begin
                    prod <= a * b;
                    acc <= prod[WACC-1:0];
                end else begin
                    prod <= {prod[WACC-1:WA+WB], a * b};
                    acc <= envuelve(prod, WACC);
                end
                val <= 0;
            end else begin
                if (en) begin
                    val <= 0;
                end else begin
                    val <= acc;
                end
            end
        end
    end
    
    function signed [WACC-1:0] envuelve(signed [WACC+7:0] v);
        if (v >> WACC)
            return v - (1 << WACC);
        else
            return v & ((1 << WACC) - 1);
    endfunction
endmodule
