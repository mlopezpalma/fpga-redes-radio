// ADC sigma-delta con un comparador LVDS (44b): la entrada diferencial compara
// la señal (P) con la tensión de un RC (N); un biestable decide el bit y lo
// devuelve al RC por una patilla. El CIC de 29a convierte los bits en muestras.
module sd_lvds #(
    parameter R    = 256,   // diezmado: sobremuestreo
    parameter N    = 3,     // etapas del CIC
    parameter WOUT = 16     // bits de la salida
) (
    input  wire                   clk,
    input  wire                   rst,
    input  wire                   comp,   // salida del receptor LVDS: v_in > v_RC
    output reg                    fb,     // a la patilla que carga el RC
    output wire signed [WOUT-1:0] y,
    output wire                   y_val
);
    // el bucle: un solo biestable entre el comparador y la patilla
    always @(posedge clk)
        fb <= rst ? 1'b0 : comp;

    // copia del bit para la lógica (segundo biestable: sincronizador) y validez
    reg b2, v1, v2;
    always @(posedge clk) begin
        b2 <= fb;
        v1 <= ~rst;
        v2 <= v1 & ~rst;
    end
    wire signed [1:0] xb = b2 ? 2'sb01 : 2'sb11;   // bit 1 -> +1, bit 0 -> -1

    cic_dec #(.R(R), .N(N), .M(1), .WIN(2), .WOUT(WOUT)) u_cic
        (.clk(clk), .rst(rst), .x(xb), .x_val(v2), .y(y), .y_val(y_val));
endmodule
