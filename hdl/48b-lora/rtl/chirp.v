// Generador de chirps de LoRa (48b): M = 2^SF muestras por símbolo, una por chip.
// k = (s + n) mod M es la frecuencia; la fase p (en 1/M de vuelta) acumula k − M/2.
// La tabla de M palabras {cos, sen} la escribe modelo.py (chirp_sfSF.hex).
module chirp #(
    parameter SF    = 7,
    parameter TABLA = "chirp_sf7.hex"
) (
    input  wire               clk,
    input  wire               rst,
    input  wire               en,        // avanza una muestra
    input  wire [SF-1:0]      s,         // símbolo: se lee cuando pide = 1
    output wire               pide,      // primera muestra de un símbolo
    output reg                val,       // re, im válidas (2 ciclos tras en)
    output reg                ini,       // primera muestra del símbolo en la salida
    output reg  signed [15:0] re,
    output reg  signed [15:0] im
);
    localparam M = 1 << SF;
    reg [31:0] tabla [0:M-1];
    initial $readmemh(TABLA, tabla);

    // etapa 1: contador de chip n, símbolo guardado y fase
    reg  [SF-1:0] n, sg, p;
    wire [SF-1:0] k = ((n == 0) ? s : sg) + n;    // mod M: se pierde el acarreo
    assign pide = en & (n == 0);
    reg  [SF-1:0] p1;
    reg           v1, i1;
    always @(posedge clk) begin
        if (rst) begin
            n  <= 0;
            p  <= 0;
            v1 <= 1'b0;
        end else begin
            v1 <= en;
            if (en) begin
                n <= n + 1'b1;
                p <= p + (k ^ (M >> 1));   // k − M/2 mod M: invierte el bit alto
                if (n == 0) sg <= s;
            end
        end
        p1 <= p;
        i1 <= en & (n == 0);
    end

    // etapa 2: lectura síncrona de la tabla (BRAM)
    always @(posedge clk) begin
        {re, im} <= tabla[p1];
        val      <= rst ? 1'b0 : v1;
        ini      <= rst ? 1'b0 : (v1 & i1);
    end
endmodule
