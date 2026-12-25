module fir_hls(
    input  wire clk,
    input  wire rst_n, // el sincronismo es activo alto (no bajo)
    input  wire [15:0] x_dato,
    input  wire x_valido,
    output reg y_listo,
    output reg signed [15:0] y_dato
);

reg signed [15:0] y_reg[16]; // registro de salida con el mismo tamaño que las entradas

reg signed [15:0] h; // coeficientes en Q1.15 (redondeados)
reg signed [15:0] x_ant, linea[16], accu;

wire y_valido; // Agregué esta línea
wire y_listo;  // Agregué esta línea

always @(posedge clk) begin
    if (!rst_n) begin
        y_listo <= 0;
        y_dato <= 0;
        for (int i = 0; i < 16; i++) begin
            y_reg[i] <= 0;
        end
    end else begin
        // procesa la entrada en cada ciclo
        if (x_valido) begin
            x_ant <= x_dato;
            linea[15] <= x_dato;
            for (int i = 14; i >= 1; i--) begin
                linea[i] <= linea[i + 1];
            end
        end

        // calcula la salida en cada ciclo
        if ((~y_valido | y_listo) && x_ant != 0) begin
            accu <= 0;
            for (int k = 15; k >= 0; k--) begin
                accu <= accu + h[k] * linea[k];
            end
            y_reg[15] <= (accu + (1 << 14)) >> 15;
        end

        // actualiza el registro de salida en cada ciclo
        for (int i = 15; i >= 1; i--) begin
            y_reg[i] <= y_reg[i + 1];
        end

        // calcula la señal de listo
        if ((~y_valido | y_listo) && x_ant != 0) begin
            y_listo <= 1;
        end else begin
            y_listo <= 0;
        end

        // actualiza el valor de salida (registrada)
        y_dato <= y_reg[1];

        // actualiza la señal de válido
        if ((~y_valido | y_listo) && x_ant != 0) begin
            y_valido <= 1;
        end else begin
            y_valido <= 0;
        end
    end
end

// carga los coeficientes en Q1.15 (redondeados)
initial begin
    $readmemh("fir_coef.vh", h);
end

endmodule
