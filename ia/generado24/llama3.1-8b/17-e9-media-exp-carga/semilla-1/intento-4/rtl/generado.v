module media_exp_carga #(parameter W = 16, K = 4, G = 4) (
    input clk,
    input rst,
    input signed [W-1:0] x,
    input x_val,
    input carga,
    output reg signed [W-1:0] acc,
    output reg signed [W-1:0] y
);

reg signed [W-1:0] y_val;

always @(posedge clk) begin
    if (rst) begin
        acc <= 0;
        y <= 0;
        y_val <= 0;
    end else if (x_val && carga) begin
        acc <= x << G; // Cargar el acumulador con el valor actual de x
        y <= (acc + (1 << (G-1))) >> G; // Actualizar la salida media exponencial
        y_val <= 1; // Señal de validación para la salida media exponencial
    end else if (!carga) begin
        acc <= acc + ((x << G) - acc) >> K; // Actualizar el acumulador sin carga
        y <= (acc + (1 << (G-1))) >> G; // Actualizar la salida media exponencial
        y_val <= 0; // Señal de validación para la salida media exponencial
    end else begin
        acc <= acc; // Mantener el valor del acumulador sin cambios
        y <= (acc + (1 << (G-1))) >> G; // Actualizar la salida media exponencial
        y_val <= 0; // Señal de validación para la salida media exponencial
    end
end

endmodule
