module booth #(parameter W = 16) (
    input  wire clk,
    input  wire rst_n, // Síncrono, activo bajo
    input  wire inicio,
    input  [W-1:0] a, // Multiplicando (signo)
    input  [W-1:0] b, // Multiplicador (signo)
    output reg [(2*W)-1:0] p, // Producto (signo)
    output reg listo
);

reg [W-1:0] acumulador;
reg [W-1:0] multiplicando_desplazado;
reg [W-1:0] multiplicador_desplazado;
reg [(2*W)-1:0] producto_intermedio;

reg [2:0] d; // Dígito de Booth

always @(posedge clk or posedge rst_n) begin
    if (rst_n == 1'b0) begin
        acumulador <= 0;
        multiplicando_desplazado <= a;
        multiplicador_desplazado <= b;
        producto_intermedio <= 0;
        listo <= 0;
        d <= 3'b000; // Inicializa dígito de Booth a 0
    end else if (inicio == 1'b1) begin
        // Carga operandos
        acumulador <= a;
        multiplicando_desplazado <= a;
        multiplicador_desplazado <= b;
        producto_intermedio <= 0;
        listo <= 0;
        d <= 3'b000; // Inicializa dígito de Booth a 0
    end
end

always @(posedge clk or posedge rst_n) begin
    if (rst_n == 1'b0 || inicio == 1'b1) begin
        // Procesa dígito de Booth
        case ({multiplicador_desplazado[W-2:W-3], multiplicador_desplazado[W-4]})
            3'b000: d <= 3'b000; // Suma al acumulador
            3'b001: d <= 3'b001; // ±am
            3'b010: d <= 3'b010; // ±2am
            default: $error("Dígito de Booth no válido");
        endcase

        if (d != 3'b000) begin
            // Desplaza operandos
            multiplicando_desplazado <= multiplicando_desplazado << 2;
            multiplicador_desplazado <= multiplicador_desplazado >> 2;

            case (d)
                3'b000: producto_intermedio <= acumulador; // Suma al acumulador
                3'b001: producto_intermedio <= acumulador + multiplicando_desplazado; // ±am
                3'b010: producto_intermedio <= acumulador - multiplicando_desplazado; // ±2am
                default: $error("Dígito de Booth no válido");
            endcase

            if (d[W-1] == 1'b0 && d[W-2:W-3] != 3'b000) begin
                // Se ha procesado W/2 ciclos, pone producto y espera un ciclo más para listo
                p <= producto_intermedio;
            end

            if (d == 3'b111) begin
                listo <= 1'b1;
            end
        end else if (inicio == 1'b0 && !listo) begin
            // Se ha llegado al final del proceso, espera un ciclo más para listo
            listo <= 1'b1;
        end
    end
end

endmodule
