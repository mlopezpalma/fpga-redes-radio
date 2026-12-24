// Barrido de LED con botón de cambio de sentido (ejercicio 6.8).
// Un punto de luz recorre N_LED LED de ida y vuelta, un paso cada DIV ciclos.
// El botón (asíncrono) pasa por un sincronizador y un antirrebote de 2^M
// ciclos; cada pulsación invierte el sentido del barrido. Salidas activas a 1.
module barrido_sentido #(
    parameter N_LED = 6,      // LED de la placa (al menos 2)
    parameter DIV   = 4,      // ciclos de reloj por paso del barrido
    parameter M     = 3       // bits del antirrebote (los de cada placa: placas/)
) (
    input  wire             clk,
    input  wire             rst,     // síncrono, activo a nivel alto
    input  wire             boton,   // asíncrono, 1 = pulsado
    output reg  [N_LED-1:0] led,     // 1 = encendido
    output reg              dir      // 0 = hacia el bit alto
);
    localparam WD = (DIV > 1) ? $clog2(DIV) : 1;   // bits del divisor

    // 1) sincronizador de dos biestables y antirrebote
    reg         s1, s2, estable, previo, pulso;
    reg [M-1:0] cr;                  // ciclos seguidos con s2 != estable
    always @(posedge clk) begin
        if (rst) begin
            s1 <= 1'b0; s2 <= 1'b0; estable <= 1'b0; previo <= 1'b0;
            cr <= 0; pulso <= 1'b0;
        end else begin
            s1 <= boton;
            s2 <= s1;
            if (s2 == estable)
                cr <= 0;
            else if (&cr) begin      // 2^M ciclos distinto: lo acepta
                estable <= s2;
                cr <= 0;
            end else
                cr <= cr + 1'b1;
            previo <= estable;
            pulso <= estable & ~previo;   // flanco de subida ya limpio
        end
    end

    // 2) divisor: un pulso «paso» cada DIV ciclos
    reg [WD-1:0] cuenta;
    reg          paso;
    always @(posedge clk) begin
        if (rst || cuenta == DIV - 1) begin
            cuenta <= 0;
            paso <= ~rst;
        end else begin
            cuenta <= cuenta + 1'b1;
            paso <= 1'b0;
        end
    end

    // 3) barrido de ida y vuelta: un registro con un solo 1
    always @(posedge clk) begin
        if (rst) begin
            led <= 1;
            dir <= 1'b0;
        end else if (pulso)
            dir <= ~dir;             // la pulsación gana al paso
        else if (paso) begin
            if (!dir && led[N_LED-1]) begin
                dir <= 1'b1;
                led <= led >> 1;
            end else if (dir && led[0]) begin
                dir <= 1'b0;
                led <= led << 1;
            end else if (!dir)
                led <= led << 1;
            else
                led <= led >> 1;
        end
    end
endmodule
