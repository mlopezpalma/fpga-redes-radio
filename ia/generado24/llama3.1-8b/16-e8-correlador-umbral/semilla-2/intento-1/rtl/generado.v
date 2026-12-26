module correlador_umbral(
    clk,
    rst,
    val,
    x,
    y,
    det,
    listo
);

parameter LN = 6;
parameter B = 8;
parameter W = 2*B + LN;
parameter UMBRAL = 259416;

reg signed [W-1:0] y_reg;
reg det_reg;
reg listo_reg;

wire signed [B-1:0] x_in;
wire val_in;
wire clk, rst;

// ROM de coeficientes
reg [LN-1:0] coef [0:B-1];
initial begin
    for (int i = 0; i < B; i++) begin
        coef[i] = $readmemh("coef.hex", i);
    end
end

// Correlador
always @(posedge clk) begin
    if (rst) begin
        y_reg <= 0;
        det_reg <= 0;
        listo_reg <= 0;
    end else begin
        if (val_in) begin
            // Calcula la suma del bloque
            y_reg <= {y_reg[W-1], x_in} >> LN;
        end

        // Detector de umbral
        if (y_reg > UMBRAL) begin
            det_reg <= 1;
        end else begin
            det_reg <= 0;
        end

        // Listo para el siguiente bloque
        if ((W-1) == y_reg[W-1]) begin
            listo_reg <= 1;
        end else begin
            listo_reg <= 0;
        end
    end
end

// ROM de coeficientes sincrona
reg [LN-1:0] coef_sync [0:B-1];
always @(posedge clk) begin
    for (int i = 0; i < B; i++) begin
        if (rst) begin
            coef_sync[i] <= 0;
        end else begin
            coef_sync[i] <= coef[i];
        end
    end
end

// Correlador sincrona
always @(posedge clk) begin
    if (rst) begin
        y_reg <= 0;
        det_reg <= 0;
        listo_reg <= 0;
    end else begin
        if (val_in) begin
            // Calcula la suma del bloque
            y_reg <= {y_reg[W-1], x_in} >> LN;
        end

        // Detector de umbral
        if (y_reg > UMBRAL) begin
            det_reg <= 1;
        end else begin
            det_reg <= 0;
        end

        // Listo para el siguiente bloque
        if ((W-1) == y_reg[W-1]) begin
            listo_reg <= 1;
        end else begin
            listo_reg <= 0;
        end
    end
end

// Salidas
assign y = y_reg >> LN;
assign det = det_reg;
assign listo = listo_reg;

endmodule
