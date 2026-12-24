// Módulo bnn: red binaria 784-N1-10 con XNOR, popcount y umbral.
module bnn (
    input clk,
    input rst,
    output reg [31:0] ent_val,
    output reg [31:0] ent_dato,
    output reg [31:0] listo,
    output reg [31:0] val_sal,
    output reg [7:0] clase,
    output reg [7:0] punt,
    input [15:0] w [0:(N1/P)*(N2/P)],
    input [15:0] t [(N1/P)]
);

// Definición de constantes
parameter N0 = 784;
parameter N1 = 128;
parameter N2 = 10;
parameter S = 16;
parameter P = 8;
parameter BT = 10;

// Registros y señales de entrada/salida
reg [N0-1:0] red_binaria [0:(N1/P)];
reg [7:0] contador [(N1/P)];
reg [(BT-1):0] cuenta [(N1/P)];
reg [7:0] h [(N1/P)];
reg [7:0] z [(N2)];

// Módulo popcount
wire [(S-1):0] popcount [(N1/P)];

assign popcount[i] = (contador[i][BT-1] == 10'b0000000000) ? contador[i][BT-2] : contador[i][BT-1];

// Módulo XNOR y suma de contadores
for (genvar i=0; i<(N1/P); i++) begin
    assign red_binaria[i] = (|{w[P*i+S-1:P*i], t[i]});
end

for (genvar j=0; j<N2; j++) begin
    reg [(BT-1):0] suma [(N1/P)];
    for (genvar i=0; i<(N1/P); i++) begin
        assign suma[i] = red_binaria[P*i][7] ? cuenta[i] : 10'b0000000000;
    end

    // Suma de contadores y obtención del valor máximo
    reg [(BT-1):0] maximo [(N2)];
    for (genvar i=0; i<N2; i++) begin
        assign maximo[i] = suma[P*i][BT-1] == 10'b0000000000 ? suma[P*i][BT-2] : suma[P*i][BT-1];
    end

    // Obtención de la clase y puntuación
    reg [(7):0] clase_salida;
    reg [(7):0] punt_salida;

    always @(posedge clk) begin
        if (rst == 1'b1) begin
            clase_salida <= 8'd0;
            punt_salida <= 8'd0;
        end else begin
            // Obtención de la clase y puntuación
            for (genvar i=0; i<N2; i++) begin
                if (maximo[i] > maximo[clase_salida]) begin
                    clase_salida <= i;
                    punt_salida <= maximo[i];
                end
            end

            // Actualización de la señal de salida
            val_sal <= 1'b0;
            listo <= 1'b0;
            if (cnt == N2) begin
                val_sal <= 1'b1;
                listo <= 1'b1;
            end
        end
    end

    // Obtención del valor máximo en cada neurona oculta
    reg [(BT-1):0] maximo_oculto [(N1/P)];
    for (genvar i=0; i<(N1/P); i++) begin
        assign maximo_oculto[i] = red_binaria[P*i][7] ? cuenta[i] : 10'b0000000000;
    end

    // Obtención del valor máximo en cada neurona de salida
    reg [(BT-1):0] maximo_salida [(N2)];
    for (genvar i=0; i<N2; i++) begin
        assign maximo_salida[i] = suma[P*i][BT-1] == 10'b0000000000 ? suma[P*i][BT-2] : suma[P*i][BT-1];
    end

    // Obtención de la cuenta en cada neurona oculta
    reg [(BT-1):0] cuenta_oculto [(N1/P)];
    for (genvar i=0; i<(N1/P); i++) begin
        if (red_binaria[P*i][7]) begin
            assign cuenta_oculto[i] = popcount[i];
        end else begin
            assign cuenta_oculto[i] = 10'b0000000000;
        end
    end

    // Actualización de la cuenta en cada neurona oculta
    reg [(BT-1):0] suma_contadores [(N1/P)];
    for (genvar i=0; i<(N1/P); i++) begin
        assign suma_contadores[i] = red_binaria[P*i][7] ? popcount[i] : 10'b0000000000;
    end

    // Actualización de la cuenta en cada neurona oculta
    for (genvar i=0; i<(N1/P); i++) begin
        if (red_binaria[P*i][7]) begin
            assign cuenta[i] = suma_contadores[i];
        end else begin
            assign cuenta[i] = 10'b0000000000;
        end
    end

    // Obtención del valor máximo en cada neurona oculta
    reg [(BT-1):0] maximo_oculto [(N1/P)];
    for (genvar i=0; i<(N1/P); i++) begin
        assign maximo_oculto[i] = red_binaria[P*i][7] ? cuenta[i] : 10'b0000000000;
    end

    // Obtención del valor máximo en cada neurona de salida
    reg [(BT-1):0] maximo_salida [(N2)];
    for (genvar i=0; i<N2; i++) begin
        assign maximo_salida[i] = suma[P*i][BT-1] == 10'b0000000000 ? suma[P*i][BT-2] : suma[P*i][BT-1];
    end

end

// Módulo de inicialización
initial begin
    // Inicialización de los contadores y cuentas
    for (genvar i=0; i<(N1/P); i++) begin
        contador[i] <= 10'b0000000000;
        cuenta[i] <= 10'b0000000000;
    end

    // Inicialización de la señal de salida
    val_sal <= 1'b0;
    listo <= 1'b0;

end

// Módulo de sincronización con el reloj
always @(posedge clk) begin
    // Actualización de los contadores y cuentas
    for (genvar i=0; i<(N1/P); i++) begin
        if (red_binaria[P*i][7]) begin
            contador[i] <= popcount[i];
        end else begin
            contador[i] <= 10'b0000000000;
        end

        // Actualización de la cuenta en cada neurona oculta
        assign cuenta[i] = suma_contadores[i];

        // Obtención del valor máximo en cada neurona oculta
        assign maximo_oculto[i] = red_binaria[P*i][7] ? cuenta[i] : 10'b0000000000;
    end

    // Obtención del valor máximo en cada neurona de salida
    for (genvar i=0; i<N2; i++) begin
        assign maximo_salida[i] = suma[P*i][BT-1] == 10'b0000000000 ? suma[P*i][BT-2] : suma[P*i][BT-1];
    end

end

// Módulo de sincronización con la señal de entrada
always @(posedge clk) begin
    // Actualización de la señal de entrada
    if (ent_val == 1'b0) begin
        ent_dato <= 32'h00000000;
    end else begin
        ent_dato <= 32'hffffffff;
    end

end

// Módulo de sincronización con la señal de salida
always @(posedge clk) begin
    // Actualización de la señal de salida
    if (cnt == N2) begin
        val_sal <= 1'b1;
        listo <= 1'b1;
    end else begin
        val_sal <= 1'b0;
        listo <= 1'b0;
    end

end

// Módulo de sincronización con la señal de salida
always @(posedge clk) begin
    // Actualización de la señal de salida
    if (cnt == N2) begin
        clase <= clase_salida;
        punt <= punt_salida;
    end else begin
        clase <= 8'd0;
        punt <= 8'd0;
    end

end

// Módulo de sincronización con la señal de salida
always @(posedge clk) begin
    // Actualización del contador de ciclos
    cnt <= cnt + 1;

end

endmodule
