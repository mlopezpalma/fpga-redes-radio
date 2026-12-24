// 21-e10 (solución de 21a): el núcleo, con la polaridad POL por canal.
// La cuenta avanza cada PRESC+1 ciclos y va de 0 a PERIODO; canal i a 1
// mientras cuenta < cmp_i. fin_set dura un ciclo, el del paso a 0.
// Escrito a mano: no depende del bus ni del mapa de registros.
module pwm_nucleo #(
    parameter W = 16                       // bits de la cuenta
) (
    input  wire         clk,
    input  wire         rst,
    input  wire         en,
    input  wire [7:0]   presc,
    input  wire [3:0]   pol,               // 21-e10: polaridad por canal
    input  wire [W-1:0] periodo,
    input  wire [W-1:0] cmp0, cmp1, cmp2, cmp3,
    output reg  [W-1:0] cuenta,
    output wire         fin_set,
    output reg  [3:0]   pwm_o
);
    reg  [7:0] p;                          // contador del preescalado
    wire paso = en & (p == presc);
    assign fin_set = paso & (cuenta == periodo);

    always @(posedge clk) begin
        if (rst) begin
            p <= 8'd0;
            cuenta <= {W{1'b0}};
            pwm_o <= 4'b0000;
        end else if (~en) begin            // parado: nivel de reposo POL
            p <= 8'd0;
            cuenta <= {W{1'b0}};
            pwm_o <= pol;
        end else begin
            p <= paso ? 8'd0 : p + 8'd1;
            if (paso)
                cuenta <= fin_set ? {W{1'b0}} : cuenta + 1'b1;
            // salida registrada: comparadores sobre la cuenta actual
            pwm_o <= pol ^ {cuenta < cmp3, cuenta < cmp2,
                            cuenta < cmp1, cuenta < cmp0};
        end
    end
endmodule
