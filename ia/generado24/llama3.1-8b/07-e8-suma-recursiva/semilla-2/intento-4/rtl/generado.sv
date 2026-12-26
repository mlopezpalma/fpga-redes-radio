module suma_recursiva #(parameter W=12, parameter N=8) (
    input clk,
    input rst_n,
    input ent_val,
    input signed [W-1:0] x,
    output reg signed [W+N-1:0] y,
    output sal_val
);

reg [$clog2(N):0] registros [N-1:0];
reg [$clog2(N):0] registro_actual;

always @(posedge clk)
begin
    if (rst_n == 0)
        begin
            registros <= '{default'0};
            registro_actual <= '0;
        end
    else if (ent_val && !rst_n)
        begin
            registros[registro_actual] = x[N-1:0];
            registro_actual = registro_actual + 1;
        end
end

always @(posedge clk)
begin
    sal_val <= 0;
    if (!rst_n && ent_val)
        sal_val <= 0;
    else if (ent_val && registro_actual == N-1)
        sal_val <= 1;
end

always @(posedge clk)
begin
    y <= {W{1'b0}};
    if (sal_val)
        begin
            y = registros[0] + x - {N{x[N-1]};
        end
end

endmodule
