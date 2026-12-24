module mezclador_iq (
    input clk,
    input rst,
    input signed [W-1:0] x,
    output reg signed [(W+1):0] i,
    output reg signed [(W+1):0] q
);

parameter W = 12;
parameter A = 16;

reg signed [A-1:0] coseno, seno;
reg signed [W-1:0] x_d;

nco nco_module (
    .clk(clk),
    .fcw(16'd0), // Inicializar con un valor arbitrario
    .coseno(coseno),
    .seno(seno)
);

always @(posedge clk)
begin
    if (rst)
        begin
            coseno <= '0;
            seno <= '0;
        end
    else
        begin
            coseno <= nco_module.coseno;
            seno <= nco_module.seno;
        end
end

always @(posedge clk)
begin
    if (rst || x == 15'd0)
        begin
            i <= '0;
            q <= '0;
        end
    else
        begin
            x_d <= x;
            coseno_calc <= (coseno * x_d + 2**14) >>> 15;
            seno_calc <= ((2**14 - x_d * seno) >>> 15);
            i <= coseno_calc;
            q <= seno_calc;
        end
end

reg signed [(W+1):0] i_reg, q_reg;

always @(posedge clk)
begin
    if (rst || x == 15'd0)
        begin
            i_reg <= '0;
            q_reg <= '0;
        end
    else
        begin
            i_reg <= i;
            q_reg <= q;
        end
end

assign i = i_reg;
assign q = q_reg;

initial
begin
    rst <= 1'b1;
    #4rst <= 1'b0;
end

reg signed [(W+1):0] coseno_calc, seno_calc;

endmodule

module nco (
    input clk,
    input [A-1:0] fcw,
    output reg signed [A-1:0] coseno,
    output reg signed [A-1:0] seno
);

parameter A = 16;
parameter P = 12; // Número de ciclos por muestra

reg signed [P-1:0] theta;

always @(posedge clk)
begin
    if (theta == '0)
        begin
            theta <= fcw;
        end
end

always @(posedge clk)
begin
    coseno <= theta[A-2:A-2];
    seno <= -theta[A-1:A-1];
end

initial
begin
    theta <= '0;
end

endmodule
