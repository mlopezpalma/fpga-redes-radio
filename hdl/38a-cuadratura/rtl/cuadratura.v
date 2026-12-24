// Decodificador de encoder en cuadratura (x4) con las dos medidas de velocidad:
// por cuenta (vel: flancos en cada intervalo entre pulsos de muestra) y por
// periodo (per: ciclos de reloj entre dos flancos de subida de A).
module cuadratura #(
    parameter PW = 32,             // bits de la posición
    parameter VW = 16,             // bits de la velocidad por cuenta
    parameter TW = 24              // bits del periodo
) (
    input  wire                 clk,
    input  wire                 rst,
    input  wire                 a, b,      // del encoder, asíncronas
    input  wire                 muestra,   // un ciclo cada T segundos
    output reg  signed [PW-1:0] pos,       // flancos contados con signo
    output reg  signed [VW-1:0] vel,       // flancos en el último intervalo
    output reg         [TW-1:0] per,       // ciclos entre subidas de A
    output reg                  sentido,   // 1: B adelanta a A
    output reg                  val,       // vel nueva
    output reg                  err        // A y B cambiaron a la vez
);
    // sincronizador de dos biestables y un tercero para ver el cambio;
    // en el reset se llena con la entrada para no contar un flanco falso
    reg [2:0] sa, sb;
    always @(posedge clk) begin
        sa <= rst ? {3{a}} : {sa[1:0], a};
        sb <= rst ? {3{b}} : {sb[1:0], b};
    end
    wire ca = sa[2] ^ sa[1];               // A ha cambiado
    wire cb = sb[2] ^ sb[1];               // B ha cambiado
    wire atras = sa[2] ^ sb[1];            // 0 si A adelanta a B

    reg signed [PW-1:0] pos_ant;
    reg        [TW-1:0] cuenta;
    always @(posedge clk) begin
        if (rst) begin
            pos <= 0;  pos_ant <= 0;  vel <= 0;  val <= 1'b0;  err <= 1'b0;
            per <= {TW{1'b1}};  cuenta <= 0;  sentido <= 1'b0;
        end else begin
            // posición: un paso por cada flanco válido
            if (ca ^ cb) begin
                pos     <= atras ? pos - 1'b1 : pos + 1'b1;
                sentido <= atras;
            end
            if (ca & cb)
                err <= 1'b1;                   // se ha perdido un paso
            // velocidad por cuenta: diferencia de posiciones
            val <= muestra;
            if (muestra) begin
                vel     <= pos - pos_ant;      // se queda con VW bits
                pos_ant <= pos;
            end
            // velocidad por periodo: ciclos entre subidas de A
            if (ca & sa[1]) begin
                per    <= cuenta;
                cuenta <= 1;
            end else if (cuenta != {TW{1'b1}})
                cuenta <= cuenta + 1'b1;
            else
                per <= cuenta;                 // parado: per satura
        end
    end
endmodule
