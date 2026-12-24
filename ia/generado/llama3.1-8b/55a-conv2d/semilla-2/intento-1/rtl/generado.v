module conv3x3 #(parameter ANCHO, CI, CO, PI, PO, CAPA) (
    input  wire [ANCHO-1:0] x [CI-1:0],
    output reg [(CO*PI)-1:0] val_s,
    output reg [(CO*PI)-1:0] sof_s
);

// Ventana 3x3 de Sobel
module ventana3x3 #(parameter BPP = 8*CI) (
    input  wire [BPP-1:0] x_in [CI-1:0],
    output reg [(CO*PI)-1:0] val_out,
    output reg [(CO*PI)-1:0] sof_out
);

// Instancia ventana3x3 con BPP = 8*CI
ventana3x3 ventana (
    .x_in(x),
    .val_out(val_s),
    .sof_out(sof_s)
);

// Rom para almacenar pesos
reg [(PI*PO)-1:0] p_weights [CAPA-1:0];

initial begin
    // Cargar pesos desde archivo
    $readmemh("c<CAPA>_pesos.hex", p_weights);
end

// Módulo de convolución
module conv_module #(parameter PI, PO) (
    input  wire [(PI*PO)-1:0] x_in,
    output reg [(PI*PO)-1:0] y_out
);

reg [(PI*PO)-1:0] acum [CAPA-1:0];

always @(posedge clk) begin
    // Copiar ventana y calcular productos de píxel sin signo por peso con signo
    for (int k = 0; k < CAPA; k++) begin
        acum[k] = {9*PI*PO{p_weights[k][og*CI/PI + ig]}};
    end

    // Acumular productos y requantizar
    for (int j = 0; j < CO; j++) begin
        val_s[j*PI +: PI] = acum[0][j*PI +: PI];
        sof_s[j*PI +: PI] = acum[1][j*PI +: PI];
    end

    // ReLU y saturación a 8 bits
    for (int j = 0; j < CO; j++) begin
        val_s[j*PI +: PI] = val_s[j*PI +: PI] > 0 ? val_s[j*PI +: PI] : 0;
        sof_s[j*PI +: PI] = sof_s[j*PI +: PI] > 0 ? sof_s[j*PI +: PI] : 0;
    end

end
endmodule

// Instancia conv_module para cada ventana y capa
conv_module conv (
    .x_in(ventana.val_out),
    .y_out(val_s)
);

endmodule
