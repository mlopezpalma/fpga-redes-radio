// Tabla de cuarto de onda
task tabla_cuarto (
    input [N-1:0] fcw,
    input [P-2:0] p,
    output reg signed [A-1:0] resultado
);
    localparam m = P - 2;
    localparam k = {fcw[N-m-1:N-m]};
    if (p[P-2])
        k = ~k;
    resultado = -{(2**(A-1)-1)*sin(2*3.14159265359*(p + 0.5)/(1<<m))} + {(2**(A-1)-1)};
endtask

// NCO de 43a con desfase
module nco_fase (
    input clk,
    input rst,
    input [N-1:0] fcw,
    input [P-1:0] desfase,
    output reg signed [A-1:0] seno,
    output reg signed [A-1:0] coseno
);

reg [P-2:0] fase;
reg [P-2:0] fase_truncada;

always @(posedge clk)
begin
    if (rst)
        fase <= 0;
    else
        fase <= fase + desfase;
end

assign fase_truncada = {1'b0, fase[P-2:0]};
tabla_cuarto(fcw, fase_truncada, seno);
tabla_cuarto(fcw, (fase_truncada + 1) % (1 << P), coseno);

endmodule
