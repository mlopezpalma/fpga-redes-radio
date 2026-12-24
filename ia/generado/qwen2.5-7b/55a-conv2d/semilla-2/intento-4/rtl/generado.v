module conv3x3 #(parameter ANCHO, parameter CI, parameter CO, parameter PI, parameter PO, parameter CAPA) (
    input wire [ANCHO-1:0] val_s,
    input wire sof_s,
    output reg [7:0] val_d,
    output reg sof_d
);

localparam BPP = 8 * CI;
reg [7:0] salida[CO-1:0];
wire [3:0] og, ig;
reg [7:0] sesgo[CO-1:0];
reg [7:0] pesos[CI*PI-1:0][CAPA-1:0];
reg [8:0] acumulado[CO-1:0];
reg [3:0] pasos = 0;

initial begin
    // Inicializar sesgo y pesos con valores desde ROM (implementar lectura de ROM)
end

always @(posedge val_s || posedge sof_s) begin
    if (sof_s) begin
        pasos <= 0;
        for (int j = 0; j < CO; j++) begin
            acumulado[j] <= sesgo[j];
        end
    end else if (pasos < ANCHO / PO) begin
        og = pasos % (ANCHO / PI);
        ig = pasos / (ANCHO / PI);

        for (int k = 0; k < CI * PI; k++) begin
            int canal = k / PI;
            int pos = k % PI;

            if (canal == og && pos < PO) begin
                int indice = (og * CI + ig) * CAPA + k - og * CI;
                acumulado[ig] <= acumulado[ig] + $signed(pesos[k][indice]);
            end
        end

        pasos <= pasos + 1;
    end else begin
        for (int j = 0; j < CO; j++) begin
            int req_indice = j * CAPA / 46;
            salida[j] <= $signed({acumulado[j][7:3], 4'b0}) - m0[req_indice];
            if (salida[j] > 255) salida[j] <= 8'hFF;
            else if (salida[j] < 0) salida[j] <= 8'h00;
        end
        val_d = {CO{salida}};
        sof_d = 1'b1;
    end
end

// ROM para pesos y requantización
localparam int m0_size = CAPA / 46;
reg [7:0] m0[m0_size-1:0];

initial begin
    // Inicializar m0 con valores desde archivo m0.hex (implementar lectura de ROM)
end

// Instantiar ventana3x3 de hdl/28a-sobel con BPP = 8*CI
window3x3 #(.BPP(BPP)) ventana3x3 (
    .val_s(val_s),
    .sof_s(sof_s),
    .val_d(val_d),
    .sof_d(sof_d)
);

endmodule

module window3x3 #(parameter BPP) (
    input wire [ANCHO-1:0] val_s,
    input wire sof_s,
    output reg [7:0] val_d,
    output reg sof_d
);
// Implementación de ventana3x3 (implementar)
always @(posedge val_s || posedge sof_s) begin
    if (sof_s) begin
        // Inicializar variables
        val_d = 8'hFF; // Ejemplo de valor inicializado
        sof_d = 1'b0;  // Ejemplo de valor inicializado
    end else begin
        // Procesamiento
        val_d = 8'hFF; // Ejemplo de valor inicializado
        sof_d = 1'b0;  // Ejemplo de valor inicializado
    end
end

endmodule
