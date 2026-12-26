module cordic_vector #(parameter W = 16, ITER = 16, G = 4) (
    input clk,
    input rst,
    input signed [W-1:0] x_ent,
    input signed [W-1:0] y_ent,
    output reg signed [(W+2)-1:0] val_sal,
    output reg signed [W-1:0] x_sal,
    output wire [W-1:0] z_sal
);

// Constantes
parameter K = 1.6468;
parameter atan32_table_size = ITER;

reg signed [31:0] atan32_table[atan32_table_size-1:0];

initial begin
    for (int i = 0; i < atan32_table_size; i++) begin
        atan32_table[i] = {32'd32767, 16'd32767}[i];
    end
end

// Registros
reg signed [(W+2)-1:0] val_reg;
reg signed [W-1:0] x_reg;
reg signed [W-1:0] y_reg;

reg signed [G-1:0] z_reg;
reg signed [G-1:0] a_reg;
reg signed [2:0] crec_reg;

// Comportamiento
always @(posedge clk or posedge rst) begin
    if (rst) begin
        val_reg <= 0;
        x_reg <= 0;
        y_reg <= 0;
        z_reg <= 0;
        a_reg <= 0;
        crec_reg <= 0;
    end else begin
        // Prerrotación de π si x < 0
        if (x_ent[0] == 1) begin
            x_reg <= -x_ent;
            y_reg <= -y_ent;
            z_reg <= -(1 << ((W+2)-1));
        end

        // Etapa por iteración
        for (int i = 0; i < ITER; i++) begin
            a_reg <= atan32_table[i];

            if (y_reg[0] == 1) begin
                x_reg <= x_reg - (y_ent >> i);
                y_reg <= y_reg + (x_ent >> i);
                z_reg <= z_reg - a_reg;
                crec_reg <= crec_reg + 2'b01;
            end else begin
                x_reg <= x_reg + (y_ent >> i);
                y_reg <= y_reg - (x_ent >> i);
                z_reg <= z_reg + a_reg;
                crec_reg <= crec_reg + 2'b10;
            end

            // Redondeo
            z_reg <= (z_reg + (1 << ((W+2)-1))) % (1 << (W+2)) - (1 << ((W+2)-1));
        end

        // Acumulación del ángulo
        val_reg <= (val_reg + crec_reg) >> 3;
    end
end

// Salidas
assign x_sal = (x_reg + (1 << (G-1))) >> G;
assign z_sal = ((z_reg + (1 << (G-1))) % (1 << W)) - (1 << (W-1));
assign val_sal = (val_reg + (1 << (W+2-1))) >> 3;

endmodule
