module media_exp #(parameter W=16, parameter K=4, parameter G=4) (
    input wire clk,
    input wire rst,
    input wire x_val,
    input wire signed [W-1:0] x,
    output reg signed [W-1:0] y,
    output reg y_val
);

reg signed [W+G-1:0] acc;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        acc <= 0;
        y_val <= 0;
    end else if (x_val) begin
        acc <= acc + ((signed {G{x[W-1]} << G} - acc) >> K);
    end
end

always @(posedge clk) begin
    if (!rst) begin
        y <= (acc + 2**(G-1)) >> G;
        y_val <= x_val;
    end else begin
        y <= y; // Mantener el valor de la salida del reloj anterior
        y_val <= 0; // Resetear y_val en los flancos de reloj donde rst está activo
    end
end

endmodule
