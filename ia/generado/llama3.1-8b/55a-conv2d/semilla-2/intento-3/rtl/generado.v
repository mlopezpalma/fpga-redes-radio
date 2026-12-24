module conv3x3 #(parameter ANCHO = 32, CI = 1, CO = 2, PI = 8, PO = 9, CAPA = 1) (
    input  wire [ANCHO-1:0] x [CI-1:0],
    output reg [(CO*PI)-1:0] val_s,
    output reg [(CO*PI)-1:0] sof_s
);

reg [(PI*PO)-1:0] p_weights [CAPA-1:0];

initial begin
    // Cargar pesos desde archivo
    for (int i = 0; i < CAPA; i++) begin
        $readmemh("c<CAPA>_pesos.hex", p_weights[i]);
    end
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
reg [ANCHO-1:0] clk;

initial begin
    // Initial values for the clock and inputs
    clk <= 1'b0;
    x[0][0] <= 16'h1234;
    x[0][1] <= 16'h5678;
end

always @(posedge clk) begin
    // Clock generation
    clk <= ~clk;
end

// Instancia ventana3x3 con BPP = 8*CI
module ventana3x3 #(parameter BPP = 8*CI) (
    input  wire [BPP-1:0] x_in [CI-1:0],
    output reg [(CO*PI)-1:0] val_out,
    output reg [(CO*PI)-1:0] sof_out
);

reg [(CO*PI)-1:0] acum;

always @(posedge clk) begin
    // Convolution
    for (int i = 0; i < CAPA; i++) begin
        conv_module conv (
            .x_in({9{x_in[0][og], x_in[ig]} }),
            .y_out(acum[i])
        );
    end

    // ReLU y saturación a 8 bits
    for (int j = 0; j < CO; j++) begin
        val_out[j*PI +: PI] = acum[0][j*PI +: PI];
        sof_out[j*PI +: PI] = acum[1][j*PI +: PI];
        val_out[j*PI +: PI] = val_out[j*PI +: PI] > 0 ? val_out[j*PI +: PI] : 0;
        sof_out[j*PI +: PI] = sof_out[j*PI +: PI] > 0 ? sof_out[j*PI +: PI] : 0;
    end

end
endmodule

// Instancia ventana3x3 con BPP = 8*CI
ventana3x3 ventana (
    .x_in(x),
    .val_out(val_s),
    .sof_out(sof_s)
);

endmodule
