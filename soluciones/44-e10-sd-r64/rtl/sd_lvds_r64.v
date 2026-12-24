// Ejercicio 39.10: el ADC de 44b con R = 64, N = 2 y 12 bits de salida.
// Envoltorio: fija los parámetros sin tocar el diseño original (submódulos).
module sd_lvds_r64 (
    input  wire               clk,
    input  wire               rst,
    input  wire               comp,
    output wire               fb,
    output wire signed [11:0] y,
    output wire               y_val
);
    sd_lvds #(.R(64), .N(2), .WOUT(12)) u (.clk(clk), .rst(rst), .comp(comp), .fb(fb),
                                           .y(y), .y_val(y_val));
endmodule
