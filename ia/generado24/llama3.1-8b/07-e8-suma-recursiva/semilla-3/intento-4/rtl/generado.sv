module suma_recursiva #(
    parameter W = 12,
    parameter N = 8
) (
    input  clk,
    input  rst,
    input  ent_val,
    input signed [W-1:0] x,
    output reg signed [W+N-2:0] y,
    output reg sal_val
);

reg signed [W-1:0] x_anterior;
reg signed [W+N-2:0] y_anterior;

always @(posedge clk) begin
    if (rst) begin
        x_anterior <= 0;
        y_anterior <= 0;
        sal_val <= 0;
    end else if (ent_val) begin
        x_anterior <= x;
        y_anterior <= y_anterior + ({N{x[N-1]}} - {x_anterior});
        sal_val <= ent_val && (|y_anterior);
    end
end

assign y = y_anterior;

endmodule
