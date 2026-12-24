module neurona #(parameter BX=8, parameter BW=8, parameter NLOG=8, parameter BM=16, parameter WA=BX+BW+NLOG+1) (input clk, input rst, input val, input [7:0] x, input [15:0] w, input [7:0] sesgo, output reg val_sal, output reg [7:0] y);
    wire [WA-1:0] acc;
    reg [BM-1:0] m0;
    reg [6:0] desp;

    // Variables intermedias
    wire [23:0] prod;  // Asumimos que el producto x * w es de 24 bits (8 + 16)
    reg fin2;          // Fin de la acumulación
    wire [WA-1:0] t;   // Resultado del producto por m0 y desplazamiento
    reg [7:0] v4, v3;  // Variables para el redondeo

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            acc <= 0;
            m0 <= 1 << 15;
            desp <= 18;
            val_sal <= 0;
            y <= 0;
            fin2 <= 0; // Inicializar fin2
            prod <= 0; // Inicializar prod
        end else begin
            if (val) begin
                // Etapa 1: x * w
                prod <= {x, 1'b0} * w;
                
                // Etapa 2: Acumulador
                acc <= acc + sesgo;
                fin2 <= val & ~desp;
                if (fin2) begin
                    acc <= acc + prod;
                end
                
                // Etapa 3: Producto por m0
                t <= {acc, 1'b0} * m0 >> (desp - 1);
                
                // Etapa 4: Desplazamiento
                v4 <= t >> 1;
                v3 <= v4 + 1;
                
                // Etapa 5: Redondeo y recorte
                val_sal <= 1;
                y <= {v4, 8'b0} >> (7 - desp) & (2**BX - 1);
            end else begin
                acc <= acc;
                m0 <= m0;
                desp <= desp;
                val_sal <= 0;
                y <= y;
            end
        end
    end
endmodule
