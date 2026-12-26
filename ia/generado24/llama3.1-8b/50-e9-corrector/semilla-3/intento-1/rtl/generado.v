module corrector(
    input clk,
    input rst,
    input [111:0] msg,   // alineado a la izquierda
    input [1:0] largo,   // 1 para mensaje corto (56 bits)
    input [23:0] sindrome,
    output reg [111:0] msg_c,
    output reg ok,
    output reg corregido,
    output reg val_c
);

// tabla de síndromes precalculados
wire [112:0] tabla [0:111];

initial begin
    for (int i = 0; i < 112; i++) begin
        tabla[i] = {112{1'b0}};
        // calculo del síndrome en un bit
        tabla[i][i] = 1'b1;
        for (int j = 0; j < 24; j++)
            tabla[i] = (tabla[i] << 1) | tabla[i][25+j];
        if (tabla[i] >> 24)
            tabla[i] ^= G;
    end
end

// calculo del síndrome precalculado para cada posición de bits
wire [112:0] sindromes [0:111];

assign snd_rom = tabla[msg[111]];

// registro de la salida del corrector
reg [111:0] msg_reg;

always @(posedge clk)
    if (rst) begin
        msg_c <= 0;
        ok <= 1'b0;
        corregido <= 1'b0;
        val_c <= 0;
    end else begin
        // calculo de la salida del corrector
        case (largo)
            2'b01: begin
                for (int i = 0; i < 56; i++) begin
                    if (sindromes[i] == sindrome) begin
                        msg_c[111-i] <= ~msg_reg[111-i];
                        ok <= 1'b1;
                        corregido <= 1'b1;
                        val_c <= msg_reg[111-i];
                    end
                end
            end
            default: begin
                for (int i = 0; i < 112; i++) begin
                    if (sindromes[i] == sindrome) begin
                        msg_c[111-i] <= ~msg_reg[111-i];
                        ok <= 1'b1;
                        corregido <= 1'b1;
                        val_c <= msg_reg[111-i];
                    end
                end
            end
        endcase

        // registro de la salida del corrector
        msg_reg <= msg;
    end

// calculo de los síndromes precalculados para cada posición de bits
assign snd_rom = tabla[msg[111]];

endmodule

// definición constante del polinomio G (0x1FFF409)
parameter G = 24'h1FFF409;

