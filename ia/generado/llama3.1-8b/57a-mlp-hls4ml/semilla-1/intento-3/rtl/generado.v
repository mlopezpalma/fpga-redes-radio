// Definir las constantes
parameter W1 = 8;
parameter desp_b1 = 3;
parameter bits_h = 8;
parameter W2 = 10;
parameter desp_b2 = 4;
parameter frac_z = 12;

// Definir los tipos de datos
typedef ap_ufixed<5,1> entrada_t;
typedef ap_fixed<W1,3,AP_RND,AP_SAT> peso_t;
typedef ap_fixed<20,11> acumulador_t;
typedef ap_fixed<21,12> logit_t;
typedef ap_ufixed<bits_h,4,AP_TRN,AP_SAT> relu_t;

// Módulo raíz
module mlp_hls4ml(
    input  wire clk,
    input  wire rst,

    // Entradas
    input  wire [319:0] x,

    // Salidas
    output wire [9:0] clase,
    output wire [19:0] z,
    output wire valido
);

    // Módulo mlp
    module mlp(
        .clk(clk),
        .rst(rst),

        // Entradas
        .x(x),

        // Salidas
        .clase(clase),
        .z(z),
        .valido(valido)
    );

    // Módulo peso_calc
    module peso_calc(
        .clk(clk),
        .rst(rst),

        // Entradas
        .x(x),

        // Salidas
        .W1(W1_reg)
    );

    // Definir las variables internas del módulo mlp
    entrada_t x_reg[64];
    peso_t W1_reg[W1][64];
    acumulador_t a1_reg[W1];
    relu_t h_reg[W1];
    logit_t z_reg[W2];

    // Reglas de sincronización del módulo mlp
    always @(posedge clk) begin
        if (rst == 1'b0) begin
            // Resetear las variables internas
            for (int i = 0; i < W1; i++) begin
                a1_reg[i] <= 'd0;
                h_reg[i] <= 'd0;
            end
            z_reg <= 'd0;
        end else if (ap_start == 1'b1) begin
            // Procesar las entradas
            for (int i = 0; i < W1; i++) begin
                a1_reg[i] <= x_reg[64*i +: W1] * W1_reg[i];
                h_reg[i] <= relu_t'(a1_reg[i]);
            end

            // Calcular los logits
            z_reg <= 'd0;
            for (int j = 0; j < W2; j++) begin
                z_reg[j] += h_reg[W2-1-j] * W2_reg[W2][j];
            end

            // Actualizar las variables internas
            ap_start <= 1'b0;

            // Verificar si la salida está lista
            if (z_reg[W2-1] > 'd0) begin
                valido <= 1'b1;
                clase <= z_reg[W2-1];
                z <= z_reg;
            end else begin
                valido <= 1'b0;
            end
        end
    end

    // Definir las entradas y salidas del control de sincronización
    assign ap_idle = (valido == 1'b0) ? 'd2 : 'd0;

    // Definir los desplazamientos para los pesos
    parameter desp_W1 = $clog2(W1);
    parameter desp_b1_reg = $clog2(W1);

    // Definir las entradas y salidas de la red neuronal
    assign x_reg[64*i +: W1] = entrada_t'(x[319-(64*i+31): 319-(64*i)]);

endmodule

// Módulo para calcular los pesos
module peso_calc(
    input  wire clk,
    input  wire rst,

    // Entradas
    input  wire [319:0] x,

    // Salidas
    output wire [W1-1:0] W1_reg[W1][64]
);

    // Definir las constantes
    parameter W1 = 8;

    // Definir los tipos de datos
    typedef ap_ufixed<5,1> entrada_t;
    typedef ap_fixed<W1,3,AP_RND,AP_SAT> peso_t;

    // Reglas de sincronización
    always @(posedge clk) begin
        if (rst == 1'b0) begin
            // Resetear los pesos
            for (int i = 0; i < W1; i++) begin
                W1_reg[i] <= 'd0;
            end
        end else begin
            // Calcular los pesos
            for (int i = 0; i < W1; i++) begin
                W1_reg[i] <= entrada_t'(x[319-(64*i+31): 319-(64*i)]) * peso_t'(2**desp_W1);
            end
        end
    end

endmodule
