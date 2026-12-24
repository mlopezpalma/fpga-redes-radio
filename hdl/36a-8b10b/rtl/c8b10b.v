// Codificador y decodificador 8b/10b (Widmer y Franaszek, 1983).
// Símbolo s[9:0] = a b c d e i f g h j: s[9] sale primero por la línea.
// Byte H..A con A en el bit 0: x = byte[4:0] (5b/6b), y = byte[7:5] (3b/4b).
module c8b10b (
    input  wire       clk,
    input  wire       rst,
    // codificador
    input  wire       ent_val,
    input  wire       ent_k,      // 1: carácter de control K.x.y
    input  wire [7:0] ent_dato,
    output reg        cod_val,
    output reg  [9:0] cod,
    output reg        cod_rd,     // disparidad tras el símbolo (1 = RD+)
    // decodificador
    input  wire       dec_ent_val,
    input  wire [9:0] dec_ent,
    output reg        dec_val,
    output wire [7:0] dec_dato,
    output wire       dec_k,
    output wire       err_cod,    // no es un símbolo de la norma
    output wire       err_disp    // símbolo válido, pero no en la RD actual
);
    // ---------------------------------------------- tablas de la norma (RD-)
    function [5:0] t6(input [4:0] x);
        case (x)
            5'd0: t6 = 6'b100111;  5'd1: t6 = 6'b011101;  5'd2: t6 = 6'b101101;
            5'd3: t6 = 6'b110001;  5'd4: t6 = 6'b110101;  5'd5: t6 = 6'b101001;
            5'd6: t6 = 6'b011001;  5'd7: t6 = 6'b111000;  5'd8: t6 = 6'b111001;
            5'd9: t6 = 6'b100101;  5'd10: t6 = 6'b010101; 5'd11: t6 = 6'b110100;
            5'd12: t6 = 6'b001101; 5'd13: t6 = 6'b101100; 5'd14: t6 = 6'b011100;
            5'd15: t6 = 6'b010111; 5'd16: t6 = 6'b011011; 5'd17: t6 = 6'b100011;
            5'd18: t6 = 6'b010011; 5'd19: t6 = 6'b110010; 5'd20: t6 = 6'b001011;
            5'd21: t6 = 6'b101010; 5'd22: t6 = 6'b011010; 5'd23: t6 = 6'b111010;
            5'd24: t6 = 6'b110011; 5'd25: t6 = 6'b100110; 5'd26: t6 = 6'b010110;
            5'd27: t6 = 6'b110110; 5'd28: t6 = 6'b001110; 5'd29: t6 = 6'b101110;
            5'd30: t6 = 6'b011110; default: t6 = 6'b101011;
        endcase
    endfunction

    function [3:0] t4d(input [2:0] y);      // D.x.y; y = 7 da P7
        case (y)
            3'd0: t4d = 4'b1011; 3'd1: t4d = 4'b1001; 3'd2: t4d = 4'b0101;
            3'd3: t4d = 4'b1100; 3'd4: t4d = 4'b1101; 3'd5: t4d = 4'b1010;
            3'd6: t4d = 4'b0110; default: t4d = 4'b1110;
        endcase
    endfunction

    function [3:0] t4k(input [2:0] y);      // K.28.y
        case (y)
            3'd0: t4k = 4'b1011; 3'd1: t4k = 4'b0110; 3'd2: t4k = 4'b1010;
            3'd3: t4k = 4'b1100; 3'd4: t4k = 4'b1101; 3'd5: t4k = 4'b0101;
            3'd6: t4k = 4'b1001; default: t4k = 4'b0111;
        endcase
    endfunction

    // ---------------------------------------------- codificador: un ciclo
    reg rd;                                  // disparidad acumulada (1 = RD+)
    wire [4:0] x = ent_dato[4:0];
    wire [2:0] y = ent_dato[7:5];
    wire k28 = ent_k && (x == 5'd28);
    wire kx7 = ent_k && (y == 3'd7) &&
               (x == 5'd23 || x == 5'd27 || x == 5'd29 || x == 5'd30);
    wire [5:0] c6n = k28 ? 6'b001111 : t6(x);
    wire des6 = (c6n[0] + c6n[1] + c6n[2] + c6n[3] + c6n[4] + c6n[5]) != 3'd3;
    wire [5:0] c6 = (rd && (des6 || x == 5'd7)) ? ~c6n : c6n;
    wire rd6 = rd ^ des6;
    wire alt = (y == 3'd7) && (kx7 ||
               (!rd6 && (x == 5'd17 || x == 5'd18 || x == 5'd20)) ||
               ( rd6 && (x == 5'd11 || x == 5'd13 || x == 5'd14)));
    wire [3:0] c4n = k28 ? t4k(y) : (alt ? 4'b0111 : t4d(y));
    wire des4 = (c4n == 4'b1110) || (c4n == 4'b0111) || (c4n == 4'b1011) ||
                (c4n == 4'b1101);           // los cuatro de tres unos
    wire [3:0] c4 = (rd6 && (k28 || des4 || y == 3'd3)) ? ~c4n : c4n;

    always @(posedge clk)
        if (rst) begin
            rd <= 1'b0;
            cod_val <= 1'b0;
        end else begin
            cod_val <= ent_val;
            if (ent_val) begin
                cod <= {c6, c4};
                rd <= rd6 ^ des4;
                cod_rd <= rd6 ^ des4;
            end
        end

    // ---------------------------------------------- decodificador: tabla
    reg [10:0] rom [0:1023];                 // {válido RD-, válido RD+, k, byte}
    initial $readmemh("dec_tabla.hex", rom);
    reg [10:0] palabra;
    reg rd_d, rd_ant;
    wire [3:0] n1 = dec_ent[0] + dec_ent[1] + dec_ent[2] + dec_ent[3] + dec_ent[4] +
                    dec_ent[5] + dec_ent[6] + dec_ent[7] + dec_ent[8] + dec_ent[9];

    always @(posedge clk) begin
        if (dec_ent_val)
            palabra <= rom[dec_ent];          // lectura síncrona: BRAM
        if (rst) begin
            rd_d <= 1'b0;
            dec_val <= 1'b0;
        end else begin
            dec_val <= dec_ent_val;
            if (dec_ent_val) begin
                rd_ant <= rd_d;
                if (n1 > 4'd5)
                    rd_d <= 1'b1;
                else if (n1 < 4'd5)
                    rd_d <= 1'b0;
            end
        end
    end

    assign dec_dato = palabra[7:0];
    assign dec_k = palabra[8];
    assign err_cod = !(palabra[10] || palabra[9]);
    assign err_disp = !err_cod && !(rd_ant ? palabra[9] : palabra[10]);
endmodule
