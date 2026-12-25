module media_ventana #(parameter W=12, parameter N=8, parameter ARQ=2) (
    input  clk,
    input  rst,
    input  ent_val,
    input signed [W-1:0] x,
    output reg sal_val,
    output reg signed [W-1:0] y
);

// Instancia suma_ventana con W sin cambios para evitar problemas de dimensiones
suma_ventana #(W, N, ARQ) u_suma (
    .clk(clk),
    .rst(rst),
    .ent_val(ent_val),
    .x(x), // No hay problema de dimensiones aquí porque x es un reg en suma_ventana
    .sal_val(sal_val),
    .y(y_suma)
);

// Desplazamiento aritmético de log2(N) bits
reg signed [W-1:0] y_suma;
always @(posedge clk)
begin
    if (rst)
        y_suma <= 0;
    else
        begin
            if (sal_val)
                y_suma <= (y_suma + N/2) >> ARQ;
        end
end

// Salida de la media
assign y = y_suma;

endmodule
