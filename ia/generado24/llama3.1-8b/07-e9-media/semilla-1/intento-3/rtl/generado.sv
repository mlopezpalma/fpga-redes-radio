module media_ventana #(parameter W=12, parameter N=8, parameter ARQ=2) (
    input  clk,
    input  rst,
    input  ent_val,
    input signed [W-1:0] x,
    output reg sal_val,
    output reg signed [15:0] y
);

// Instancia suma_ventana con W ampliado a 15 bits para evitar padding
suma_ventana #(15, N, ARQ) u_suma (
    .clk(clk),
    .rst(rst),
    .ent_val(ent_val),
    .x(x),
    .sal_val(sal_val),
    .y(y_suma)
);

// Desplazamiento aritmético de log2(N) bits
reg signed [15:0] y_suma;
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
assign y = {16{y_suma[15]}}; // Redondeo hacia abajo para mantener 12 bits de significado

endmodule
