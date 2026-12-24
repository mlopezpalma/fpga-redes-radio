// Alineador de comas: busca 0011111 o 1100000 (K.28.1, K.28.5, K.28.7) en los
// diez desfases posibles de dos palabras seguidas y fija el desfase.
module alineador (
    input  wire       clk,
    input  wire       rst,
    input  wire       ent_val,    // hay palabra nueva en este ciclo
    input  wire [9:0] ent,        // palabra del deserializador; ent[9] llegó primero
    output reg  [9:0] sal,        // símbolo alineado
    output reg        coma,       // la salida es un carácter con coma
    output reg        bloqueado,  // ya se ha visto una coma
    output reg  [3:0] desfase
);
    reg  [9:0]  prev;
    wire [19:0] w = {prev, ent};
    reg  [9:0]  hay;              // hay[o]: coma en el desfase o

    integer o;
    always @* begin
        for (o = 0; o < 10; o = o + 1)
            hay[o] = (w[19-o -: 7] == 7'b0011111) || (w[19-o -: 7] == 7'b1100000);
    end

    // codificador de prioridad: el primer desfase con coma
    reg [3:0] nuevo;
    always @* begin
        nuevo = desfase;
        for (o = 9; o >= 0; o = o - 1)
            if (hay[o])
                nuevo = o;
    end

    always @(posedge clk)
        if (rst) begin
            prev <= 10'd0;
            desfase <= 4'd0;
            bloqueado <= 1'b0;
            coma <= 1'b0;
            sal <= 10'd0;
        end else if (ent_val) begin
            prev <= ent;
            desfase <= nuevo;
            coma <= |hay;
            if (|hay)
                bloqueado <= 1'b1;
            sal <= w[19-nuevo -: 10];   // desplazador de barril de 10 posiciones
        end
endmodule
