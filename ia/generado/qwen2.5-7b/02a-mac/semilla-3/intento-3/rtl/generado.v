module mac #(parameter WA=16, WB=16, WACC=40) (
    input wire clk,
    input wire rst,
    input wire en,
    input wire clr,
    input wire [WA-1:0] a,
    input wire [WB-1:0] b,
    output reg [WACC-1:0] acc,
    output reg val
);
    reg [2*WA-1:0] prod;

    always @(posedge clk) begin
        if (rst)
            acc <= 0;
        else if (clr && en)
            acc <= {acc[WACC-2:0], 1'b0} + prod[WACC-1:WACC-WA]; // Ensure sign extension and correct addition
        else if (en)
            acc <= {acc[WACC-2:0], 1'b0} + prod[WACC-1:WACC-WA];
    end

    always @(posedge clk) begin
        if (rst)
            val <= 0;
        else if (clr && en)
            val <= 1;
        else if (en)
            val <= 1;
    end

    always @(posedge clk) begin
        if (rst)
            prod <= 0;
        else if (en)
            prod <= a * b;
    end
endmodule
