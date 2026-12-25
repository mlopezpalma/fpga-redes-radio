module decisor_qam16 #
(
    parameter WIDTH = 16,
    parameter LATENCY = 2
)
(
    input wire clk,
    input wire rst,
    input signed [WIDTH-1:0] zi,
    input signed [WIDTH-1:0] zq,
    input wire z_val,
    input unsigned [WIDTH-1:0] umbral,
    output reg [3:0] d,
    output reg d_val
);

reg signed [WIDTH-1:0] zi_reg;
reg signed [WIDTH-1:0] zq_reg;
reg [3:0] d_reg;

// Registro para almacenar los valores de entrada y el resultado intermedio
always @(posedge clk or posedge rst) begin
    if (rst) begin
        zi_reg <= 0;
        zq_reg <= 0;
        d_reg <= 4'b0000;
        d_val <= 0;
    end else if (z_val) begin
        zi_reg <= zi;
        zq_reg <= zq;
    end
end

// Registro para almacenar el valor de salida y actualizar la validación
always @(posedge clk or posedge rst) begin
    if (rst) begin
        d_val <= 0;
    end else if (~z_val && (posedge clk)) begin
        d_val <= 1;
    end
end

// Función decide para determinar el valor de salida
function [3:0] decide(input signed [WIDTH-1:0] zi, input signed [WIDTH-1:0] zq, input unsigned [WIDTH-1:0] umbral);
    reg hi_zi;
    reg lo_zi;
    reg hi_zq;
    reg lo_zq;

    hi_zi = (zi < 0) ? 1 : 0;
    lo_zi = (abs(zi) < umbral) ? 1 : 0;
    hi_zq = (zq < 0) ? 1 : 0;
    lo_zq = (abs(zq) < umbral) ? 1 : 0;

    return {hi_zq, lo_zq, hi_zi, lo_zq};
endfunction

// Actualización del valor de salida
always @(posedge clk or posedge rst) begin
    if (rst) begin
        d <= 4'b0000;
    end else if (d_val && (posedge clk)) begin
        d <= decide(zi_reg, zq_reg, umbral);
    end
end

endmodule
