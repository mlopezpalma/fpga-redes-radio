// Módulo PRBS31 (instancia del módulo 36c-prbs)
module prbs31(
    // Entradas
    input clk,
    input rst,
    input gen_en,
    input inyecta,

    // Salidas generadoras
    output reg [15:0] gen[15:0],

    // Salida de valor de verificación
    output chk_val,

    // Salidas de verificación (chk)
    output reg [15:0] chk[15:0],

    // Errores detectados en la palabra actual
    output reg [15:0] err_pal[15:0],

    // Contador de errores totales
    output reg [31:0] errores[31:0]
);

// Instancia del módulo 36c-prbs con N = 31, T = 28 y W = 16
prbs #(
    .N(31),
    .T(28),
    .W(16)
) prbs_inst (
    .clk(clk),
    .rst(rst),
    .gen_en(gen_en),
    .inyecta(inyecta),

    // Salidas generadoras del módulo 36c-prbs
    .gen(gen[15:0]),

    // Valor de verificación del módulo 36c-prbs
    .chk_val(chk_val),

    // Verificaciones del módulo 36c-prbs (chk)
    .chk(chk[15:0]),

    // Errores detectados en la palabra actual por el módulo 36c-prbs
    .err_pal(err_pal[15:0]),

    // Contador de errores totales del módulo 36c-prbs
    .errores(errores[31:0])
);

// Banco de pruebas (2000 palabras)
initial begin
    clk = 1'b0;
    rst = 1'b1;
    gen_en = 1'b0;
    inyecta = 4'd0;

    // Generar y verificar 2000 palabras
    for (int i = 0; i < 2000; i++) begin
        #28 clk = !clk;
        if (!rst) begin
            gen_en = 1'b1;
            prbs_inst.gen[15:0] = '0;
        end else begin
            // Inyectar errores en la palabra actual
            inyecta = 4'd1;

            // Verificar el valor de verificación del módulo 36c-prbs
            if (prbs_inst.chk_val) begin
                $display("Error: Valor de verificación incorrecto");
                $stop;
            end

            // Comprobar que el contador de errores es correcto
            if (prbs_inst.errores[31:0] != 12'd12) begin
                $display("Error: Contador de errores incorrecto");
                $stop;
            end

            // Medir la proporción de unos en la palabra actual
            integer unos = 0;
            for (int j = 15; j >= 0; j--) begin
                if (prbs_inst.gen[j]) unos++;
            end

            // Verificar que la proporción de unos es correcta
            real propor_unos;
            propor_unos = (unos + 8'd0) / 16.0;
            if (abs(propor_unos - 0.5) > 1e-6) begin
                $display("Error: Proporción de unos incorrecta");
                $stop;
            end

            // Reiniciar el módulo 36c-prbs para la siguiente palabra
            rst = 1'b0;
        end
    end

    // Finalizar el banco de pruebas
    #28 clk = !clk;
end

// Fin del módulo PRBS31
endmodule
