module mlp_margen #(
    parameter N0=784, N1=32, N2=10, P=8, WA=32
) (
    input wire clk,
    input wire rst,
    input wire ent_val,
    input [63:0] ent_dato,
    output reg listo,
    output reg val_sal,
    output reg [3:0] clase,
    output reg [WA-1:0] punt,
    output reg [P-1:0] clase2,
    output reg [WA-1:0] margen
);
    // Declaración de variables internas
    reg [N0+7:0] w0 [N1-1:0];
    reg [N1+7:0] w1 [N2-1:0];
    reg [P-1:0] c1, c2;
    reg [WA-1:0] z1 [N2-1:0], m;

    // Función para obtener el argmax sin ciclos
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            listo <= 0;
            val_sal <= 0;
            clase <= 4'b0000;
            punt <= {WA{1'b0}};
            c1 <= 4'b0000;
            c2 <= 4'b0000;
            m <= {WA{1'b0}};
        end else if (ent_val) begin
            // Capa oculta 1
            for (integer i=0; i<N1; i=i+1) begin
                z1[i] = w0[i][N0:8] * ent_dato[63:0] + w0[i][7:0];
            end
            
            // Capa de salida
            for (integer j=0; j<N2; j=j+1) begin
                z1[j][WA-1:0] = z1[j][N1:8] * z1[j][8:N0] + z1[j][7:0];
            end
            
            // Obtener los índices de los dos máximos valores
            c1 = {z1[9:0][31], z1[9:0][30], z1[9:0][29], z1[9:0][28]};
            c2 = {z1[8:0][31], z1[8:0][30], z1[8:0][29], z1[8:0][28]};
            
            // Calcular el margen
            m = z1[c1] - z1[c2];
            
            // Determinar la clase con más margen y en caso de empate, elegir el índice menor
            if (m[NW-1]) begin
                val_sal <= 1;
                clase <= c1;
                punt <= z1[c1];
                c2 <= {c2[3], c2[2], c2[1], c2[0]};
                margen <= z1[c1] - z1[c2];
            end else begin
                val_sal <= 0;
                clase <= 4'b0000;
                punt <= 8'd0;
                c2 <= 4'b0000;
                margen <= 8'd0;
            end
            
            listo <= 1;
        end else begin
            listo <= 0;
        end
    end
endmodule
