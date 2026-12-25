// Módulo del filtro de un polo con a = 1 − 2^−K
module suavizado #(parameter W=16, parameter K=4) (
    input clk,
    input rst,
    input signed [W-1:0] x,
    output signed [W-1:0] val_sal,
    output signed [W+K-1:0] y
);

// Registros para el estado del filtro
reg signed [W+K-1:0] s;

always @(posedge clk) begin
    if (rst) begin
        // Inicializar los registros a 0 cuando el reloj de sincronización es alto
        s <= 'd0;
        y <= 'd0;
    end else begin
        // Actualizar el estado del filtro según la entrada y la salida anterior
        s <= s + x - (s >> K);
    end
end

// Obtener la salida suavizada redondeada al más cercano
assign val_sal = (s + (1 << (K-1))) >> K;

// Salida del estado del filtro
assign y = s;

endmodule
