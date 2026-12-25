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

wire [2:0] d; // Dígito de Booth

always @(posedge clk or posedge rst_n) begin
    if (rst_n == 1'b0) begin
        acumulador <= 0;
        multiplicando_desplazado <= a;
        multiplicador_desplazado <= b;
        producto_intermedio <= 0;
        listo <= 0;
    end else if (inicio == 1'b1) begin
        // Carga operandos
        acumulador <= a;
        multiplicando_desplazado <= a;
        multiplicador_desplazado <= b;
        producto_intermedio <= 0;
        listo <= 0;
    end
end

always @(posedge clk or posedge rst_n) begin
    if (rst_n == 1'b0) begin
        d <= 3'b000;
    end else if (inicio == 1'b1) begin
        // Procesa dígito de Booth
        d <= {multiplicador_desplazado[W-2:W-3], multiplicador_desplazado[W-4]};
    end else if (d != 3'b000) begin
        case (d)
            3'b000: producto_intermedio <= acumulador; // Suma al acumulador
            3'b001: producto_intermedio <= acumulador + multiplicando_desplazado; // ±am
            3'b010: producto_intermedio <= acumulador - multiplicando_desplazado; // ±2am
            default: $error("Dígito de Booth no válido");
        endcase

        // Desplaza operandos
        multiplicando_desplazado <= multiplicando_desplazado << 2;
        multiplicador_desplazado <= multiplicador_desplazado >> 2;

        d <= d << 1; // Desplaza dígito de Booth a la izquierda

        if (d == 3'b111) begin
            listo <= 1'b1;
        end else if (d[W-1] == 1'b0 && d[W-2:W-3] != 3'b000) begin
            // Se ha procesado W/2 ciclos, pone producto y espera un ciclo más para listo
            p <= producto_intermedio;
        end
    end
end

endmodule
