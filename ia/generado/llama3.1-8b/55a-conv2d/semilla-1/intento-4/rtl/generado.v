module conv3x3 #(parameter ANCHO = 32,
                 parameter CI = 8,
                 parameter CO = 16,
                 parameter PI = 1,
                 parameter PO = 2,
                 parameter CAPA = 5)
(
    input  wire clk,
    input  wire rst_n,

    // Entrada
    input  wire [ANCHO-1:0] x_i [CI-1:0],
    input  wire [8-1:0] b_i,

    // Salida
    output reg [CO-1:0] y_o,
    output reg [8-1:0] val_s,
    output reg [8-1:0] sof_s
);

// Instancia de ventana3x3
ventana3x3 #(.BPP(8*CI)) ventana3x3_i (
    .clk(clk),
    .rst_n(rst_n),

    // Entrada
    .x_i(x_i),
    .b_i(b_i),

    // Salida
    .y_o(y_o),
    .val_s(val_s),
    .sof_s(sof_s)
);

// ROM de pesos
reg [8-1:0] c_peso [CAPA][9];
initial begin
    for (int i = 0; i < CAPA; i++) begin
        for (int j = 0; j < 9; j++) begin
            c_peso[i][j] = $readmemh("c" + string(CAPA) + "_pesos.hex", 0);
        end
    end
end

// Requanticación y ReLU
reg [CO-1:0] acum;
always @(posedge clk) begin
    if (!rst_n) begin
        acum <= 0;
    end else begin
        // Paso k = 0
        for (int i = 0; i < CO; i++) begin
            acum[i] <= 0;
        end

        for (int i = 0; i < CI; i++) begin
            for (int j = 0; j < 9; j++) begin
                // Acumula con el sesgo en el primer paso
                if (k == 0) begin
                    acum[j] <= acum[j] + c_peso[CAPA][j]*x_i[i];
                end else begin
                    acum[j] <= acum[j];
                end
            end
        end

        // Requanticación y ReLU
        for (int i = 0; i < CO; i++) begin
            if (acum[i] > $readmemh("c" + string(CAPA) + "_req.hex", i)) begin
                acum[i] <= $readmemh("c" + string(CAPA) + "_req.hex", i);
            end else begin
                acum[i] <= 0;
            end
        end

        // Saturación a 8 bits
        for (int i = 0; i < CO; i++) begin
            if (acum[i] > 7'hFF) begin
                acum[i] <= 7'hFF;
            end else if (acum[i] < -8'h80) begin
                acum[i] <= -8'h80;
            end
        end

        // Salida de CO canales juntos
        y_o <= {acum[CO-1], acum[CO-2], ..., acum[0]};
    end
end

// Val_s y sof_s en la primera salida
always @(posedge clk) begin
    if (!rst_n) begin
        val_s <= 8'h00;
        sof_s <= 8'h00;
    end else begin
        // Primera salida
        if (k == 0) begin
            val_s <= y_o[CO-1];
            sof_s <= y_o[CO-2];
        end
    end
end

// Contador de pasos
reg [4:0] k;
initial begin
    k = 0;
end

always @(posedge clk) begin
    // Incrementa el contador en cada paso
    if (!rst_n) begin
        k <= 0;
    end else begin
        k <= k + 1;

        // Si se alcanza la cantidad de pasos, resetea el contador
        if (k == 10) begin
            k <= 0;
        end
    end
end

// Salida final
always @(posedge clk) begin
    if (!rst_n) begin
        y_o <= 0;
    end else begin
        y_o <= {y_o, 0};
    end
end

endmodule
