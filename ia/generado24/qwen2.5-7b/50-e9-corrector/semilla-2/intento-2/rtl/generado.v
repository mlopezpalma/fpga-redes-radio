module corrector (
    input clk,
    input rst,
    input [111:0] msg,
    input [11:0] largo,
    input [23:0] sindrome,
    output reg [111:0] msg_c,
    output reg ok,
    output reg corregido,
    output reg val_c
);
    parameter G = 32'h1FFF409;
    reg [23:0] tabla[111:0];
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            msg_c <= 12'd0;
            ok <= 1'b0;
            corregido <= 1'b0;
            val_c <= 1'b0;
        end else begin
            reg [23:0] mascara = 24'd0;
            
            // Pre-calcular los síndromes de un bit de error
            for (integer p = 0; p < 112; p = p + 1) begin : gen_sindrome
                if (largo[p]) begin
                    tabla[p] = {G >> 8, G >> 9, G >> 10, G >> 11};
                end else begin
                    tabla[p + 56] = {G >> 8, G >> 9, G >> 10, G >> 11};
                end
            end
            
            // Calcular la máscara de corrección
            for (integer p = 0; p < 112; p = p + 1) begin : gen_mascara
                if (sindrome == tabla[p]) begin
                    mascara |= 1 << (111 - p);
                end
            end
            
            // Aplicar la corrección si es necesario
            msg_c <= msg ^ mascara;
            ok <= sindrome == 0 || mascara != 0;
            corregido <= ok && mascara != 0;
            val_c <= ok;
        end
    end
endmodule
