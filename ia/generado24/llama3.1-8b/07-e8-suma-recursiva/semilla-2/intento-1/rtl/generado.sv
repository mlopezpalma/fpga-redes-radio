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
    else if (ent_val)
        begin
            registros[registro_actual] = x[N-1:0];
            registro_actual = registro_actual + 1;
        end
end

always @(posedge clk)
begin
    if (rst_n == 0 || !ent_val)
        sal_val <= 0;
    else
        sal_val <= (registro_actual == N);
end

always @(posedge clk)
begin
    if (sal_val)
        y <= registros[0] + x - {N{x[N-1]}};
end

endmodule
