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
            acc <= _signed_mult(a, b)[WACC-1:WACC-WA];
        else if (en)
            acc <= acc + _signed_mult(a, b)[WACC-1:WACC-WA];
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
            prod <= _signed_mult(a, b);
    end

    function [WACC-1:0] _signed_mult;
        input [WA-1:0] a;
        input [WB-1:0] b;

        reg [2*WA-1:0] tmp;

        // Simulación del producto
        tmp = a * b;  // Verilog no soporta directamente el operador *, así que lo simulamos

        if (a[WA-1] | b[WB-1]) begin
            _signed_mult = {{tmp[WACC+1], tmp[WACC-1:WACC-WA]} - (1 << WACC)};
        end else begin
            _signed_mult = tmp[WACC-1:WACC-WA];
        end
    endfunction
endmodule
