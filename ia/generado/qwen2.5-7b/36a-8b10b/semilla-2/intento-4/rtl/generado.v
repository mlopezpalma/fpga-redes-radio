module c8b10b (
    input wire clk,
    input wire rst,
    input wire ent_val,
    input wire [7:0] ent_dato,
    input wire [5:0] ent_k,
    output reg cod_val,
    output reg [9:0] cod,
    output reg cod_rd,
    input wire dec_ent_val,
    input wire [9:0] dec_ent,
    output reg dec_val,
    output reg [7:0] dec_dato,
    output reg [5:0] dec_k,
    output reg err_cod,
    output reg err_disp
);

parameter RD_MINUS = 1;
parameter RD_PLUS = 0;

reg [4:0] x, y;
reg [9:0] c6, c4, s;
reg rd6, rd4;
reg [31:0] dec_tabla[1023:0];

initial begin
    // Leer la tabla de decodificación desde el archivo hex
    $readmemh("rtl/dec_tabla.hex", dec_tabla);
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        cod_val <= 0;
        cod <= 0;
        cod_rd <= RD_MINUS;
        err_cod <= 0;
        err_disp <= 1;
        rd6 <= 0;
        rd4 <= 0;
    end else begin
        x = ent_dato[7:5];
        y = ent_dato[4:0];

        if (ent_val) begin
            // Codificación de 5b/6b
            c6 = dec_tabla[(ent_k << 8 | x) + 28 * ent_k][9:0];
            rd6 = cod_rd ^ (c6[3] != 3);
            if (x == 7 && rd6) c6 <= {c6[8], c6[6:0]};
            s = (c6 << 4) | dec_tabla[(ent_k << 8 | y) + 28 * ent_k][5:0];
            cod_val <= 1;
            cod <= s;
            rd4 = rd6 ^ (s[9] != 2);
            if ((x == 7 && rd6) || (x == 17 && !rd6) || (x == 18 && !rd6) || (x == 20 && !rd6) || (x == 11 && rd6) || (x == 13 && rd6) || (x == 14 && rd6)) s <= {~s[9], s[8:0]};
            cod_rd <= ~cod_rd;
        end else begin
            cod_val <= 0;
        end

        if (dec_ent_val) begin
            // Decodificación de 10 bits a 8b/10b
            dec_dato = dec_tabla[dec_ent][7:0];
            dec_k = dec_tabla[dec_ent][31:24];
            err_cod = dec_tabla[dec_ent][9] ^ (s[9] != 2);
            rd4 = dec_tabla[dec_ent][8] ^ (s[9] != 2);
            cod_rd <= ~cod_rd;
            if (err_cod) dec_val <= 1;
        end else begin
            dec_val <= 0;
        end
    end
end

endmodule
