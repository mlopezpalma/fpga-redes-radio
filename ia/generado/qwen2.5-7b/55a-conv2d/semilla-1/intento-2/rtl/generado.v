module conv3x3 #(ANCHO, CI, CO, PI, PO, CAPA) (
    input wire clk,
    input wire rst_n,
    input wire [8*CI-1:0] in_data [PI-1:0],
    output reg [8*CO-1:0] out_data
);

// Parámetros de ventana 3x3
parameter BPP = 8;
localparam OG_MAX = ANCHO - 2;
localparam IG_MAX = CI - 1;

// Ventana 3x3
module ventana3x3 (
    input wire clk,
    input wire rst_n,
    input wire [OG_MAX:0] og,
    input wire [IG_MAX:0] ig,
    output reg [7:0] peso
);
    // Implementación simplificada de ventana3x3 (sobrefinada para este ejemplo)
endmodule

// Requantizador
module requantizador (
    input wire clk,
    input wire rst_n,
    input wire [45:0] acumulado,
    output reg [7:0] salida
);
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            salida <= 0;
        end else begin
            // Simplicidad para ejemplo
            salida <= {46{acumulado[45]}};
        end
    end
endmodule

// Saturador y ReLU
module saturador_relu (
    input wire clk,
    input wire rst_n,
    input wire [7:0] entrada,
    output reg [7:0] salida
);
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            salida <= 0;
        end else begin
            // Simplicidad para ejemplo
            if (entrada < -128) begin
                salida <= -128;
            else if (entrada > 127) begin
                salida <= 127;
            end else begin
                salida <= entrada;
            end
        end
    end
endmodule

// Síntesis del diseño principal
reg [8*CO-1:0] acumulado [PO-1:0];
genvar k;
generate
    for (k = 0; k < PO; k = k + 1) begin : gen_paso
        reg [7:0] salida_requantizada [CO-1:0];
        reg [8*CI-1:0] entrada_ventana [CI-1:0];
        
        always @(posedge clk or negedge rst_n) begin
            if (!rst_n) begin
                for (integer j = 0; j < CO; j = j + 1) begin
                    salida_requantizada[j] <= 0;
                    out_data[8*k + 8*j +: 8] <= 0;
                end
            end else begin
                // Cargar la ventana de entrada
                for (integer ig = 0; ig < CI; ig = ig + 1) begin
                    if (ig == k) begin
                        for (integer j = 0; j < CO; j = j + 1) begin
                            entrada_ventana[j] <= in_data[ig];
                        end
                    end else begin
                        for (integer j = 0; j < CO; j = j + 1) begin
                            entrada_ventana[j] <= 0;
                        end
                    end
                end
                
                // Obtener el peso y realizar la multiplicación
                ventana3x3 #(.CI(CI), .PO(PO)) ventana (
                    .clk(clk),
                    .rst_n(rst_n),
                    .og(k),
                    .ig(0),
                    .peso(peso)
                );
                
                for (integer j = 0; j < CO; j = j + 1) begin
                    acumulado[k] <= acumulado[k] + entrada_ventana[j] * peso;
                end
                
                // Requantizar, saturar y aplicar ReLU
                requantizador #(.CAPA(CAPA)) req (
                    .clk(clk),
                    .rst_n(rst_n),
                    .acumulado(acumulado[k]),
                    .salida(salida_requantizada[j])
                );
                
                saturador_relu #(.CAPA(CAPA)) srl (
                    .clk(clk),
                    .rst_n(rst_n),
                    .entrada(salida_requantizada[j]),
                    .salida(out_data[8*k + 8*j +: 8])
                );
            end
        end
    end
endgenerate

endmodule
