module sincronizador #(parameter N = 2, D = 8) (
    input wire clk,
    input wire rst,

    // Dominio A
    output reg level_a,
    output reg pulsa_a,
    output reg [D-1:0] dato_a,
    output reg ocupado_a,

    // Dominio B
    input wire clk_b,
    input wire rst_b,

    output reg [N-1:0] nivel_b,
    output reg pulso_b,
    output reg [D-1:0] dato_b,
    output reg valido_b
);

// Sincronizador de niveles para dominio A
reg [D-1:0] registro_a;
always @(posedge clk) begin
    if (rst) begin
        registro_a <= '0;
    end else begin
        registro_a <= dato_a;
    end
end

assign level_a = registro_a[D-1];

// Sincronizador de biestables para dominio A
reg [D-1:0] registro_biestable_a;
always @(posedge clk) begin
    if (rst) begin
        registro_biestable_a <= '0;
    end else begin
        if (pulsa_a) begin
            registro_biestable_a <= ~registro_biestable_a;
        end
    end
end

assign pulsa_a = registro_biestable_a[D-1];

// Sincronizador de datos para dominio A
reg [D-1:0] registro_dato_a;
always @(posedge clk) begin
    if (rst) begin
        registro_dato_a <= '0;
    end else begin
        if (pet_a && envia_a && ~ocupado_a) begin
            registro_dato_a <= dato_a;
        end
    end
end

assign ocupado_a = pet_a ^ reconocimiento_sincronizado;

// Sincronizador de niveles para dominio B
reg [N-1:0] registro_b;
always @(posedge clk_b) begin
    if (rst_b) begin
        registro_b <= '0;
    end else begin
        for (int i = 0; i < N; i++) begin
            assign nivel_b[i] = registro_b[i];
        end
    end
end

// Detector de flanco para dominio B
reg pulso_b_f;
always @(posedge clk_b) begin
    if (rst_b) begin
        pulso_b_f <= '0;
    end else begin
        if (~pulsa_b && ~pulso_b_f) begin
            pulso_b_f <= '1;
        end else if (pulsa_b && pulso_b_f) begin
            pulso_b_f <= '0;
        end
    end
end

assign pulso_b = pulso_b_f;

// Sincronizador de datos para dominio B
reg [D-1:0] registro_dato_b;
always @(posedge clk_b) begin
    if (rst_b) begin
        registro_dato_b <= '0;
    end else begin
        if (pet_a && ~valido_b) begin
            registro_dato_b <= dato_b;
        end
    end
end

// Reconocimiento sincronizado para dominio A
reg reconocimiento_sincronizado;
always @(posedge clk) begin
    if (rst) begin
        reconocimiento_sincronizado <= '0;
    end else begin
        if (pet_a && ~ocupado_a) begin
            reconocimiento_sincronizado <= '1;
        end else if (~pet_a && ocupado_a) begin
            reconocimiento_sincronizado <= '0;
        end
    end
end

// Reconocimiento sincronizado para dominio B
reg reconocimiento_b;
always @(posedge clk_b) begin
    if (rst_b) begin
        reconocimiento_b <= '0;
    end else begin
        if (pet_a && ~valido_b) begin
            reconocimiento_b <= '1;
        end else if (~pet_a && valido_b) begin
            reconocimiento_b <= '0;
        end
    end
end

assign valido_b = reconocimiento_b;

// Reconocimiento para dominio A
reg ocupado_reconocido;
always @(posedge clk) begin
    if (rst) begin
        ocupado_reconocido <= '0;
    end else begin
        if (pet_a && ~ocupado_a) begin
            ocupado_reconocido <= '1;
        end else if (~pet_a && ocupado_a) begin
            ocupado_reconocido <= '0;
        end
    end
end

assign ocupado_a = ocupado_reconocido;

// Reconocimiento para dominio B
reg valido_reconocido;
always @(posedge clk_b) begin
    if (rst_b) begin
        valido_reconocido <= '0;
    end else begin
        if (pet_a && ~valido_b) begin
            valido_reconocido <= '1;
        end else if (~pet_a && valido_b) begin
            valido_reconocido <= '0;
        end
    end
end

assign valido_b = valido_reconocido;

endmodule
