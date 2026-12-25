`timescale 1 ns / 1 ps

module cordic_vector #(parameter W=16, ITER=16, G=4)
(
    input  wire clk,
    input  wire rst_n,

    input  signed [W-1:0] val_ent_x,
    input  signed [W-1:0] val_ent_y,

    output reg signed [(W+2)-1:0] val_sal_x,
    output reg signed [W-1:0] z_sal
);

reg signed [W-1:0] x, y;
reg signed [W-1:0] z;

wire signed [(W+2)-1:0] aux_x, aux_y;

always_ff @(posedge clk) begin
    if (~rst_n) begin
        x <= 'b0;
        y <= 'b0;
        z <= 'b0;
    end else begin
        // Prerrotación de π si x < 0:
        if (val_ent_x[W-1] == 1'b0) begin
            aux_x = -val_ent_x;
            aux_y = -val_ent_y;
        end else begin
            aux_x = val_ent_x;
            aux_y = val_ent_y;
        end

        // Etapa por iteración:
        for (int i = ITER-1; i >= 0; i--) begin
            // Decisión de cada etapa por el signo de y:
            if (aux_y[W-1] == 1'b1) begin
                aux_x = aux_x - (aux_y >> i);
                aux_y = aux_y + (aux_x >> i);
                z = z - atan32(i, W+G); // atan(2^-i)
            end else begin
                aux_x = aux_x + (aux_y >> i);
                aux_y = aux_y - (aux_x >> i);
                z = z + atan32(i, W+G); // atan(2^-i)
            end

            // Redondeo:
            z = (z + (1 << (W+G-1))) % (1 << (W+G)) - (1 << (W+G-1));
        end

        // Acumulación del ángulo:
        z_sal <= ((z + (1 << (W-1))) % (1 << W) - (1 << (W-1)));

        // Ganancia K ≈ 1,6468:
        val_sal_x <= (aux_x + (1 << (G-1))) >> G;
    end
end

// Módulo atan32(i):
module atan32 #(parameter i=0)
(
    input  wire signed [W+G-1:0] z,

    output reg signed [(W+2)-1:0] a
);

reg signed [(W+2)-1:0] aux_a;

always_comb begin
    if (i == 0) begin
        aux_a = {1'b0, 1'b0, 1'b0};
    end else begin
        aux_a = atan32(i-1);
        aux_a = aux_a << 2;
        aux_a[31:30] = z[W+G-1:W+G-2];
        aux_a = {aux_a[31], aux_a[29:0]};
    end

    a <= (aux_a + (1 << (31 - W))) >> (32 - W);
end
endmodule

// Módulo atan32(i):
module atan32 #(parameter i=0)
(
    input  wire signed [W+G-1:0] z,

    output reg signed [(W+2)-1:0] a
);

reg signed [(W+2)-1:0] aux_a;

always_comb begin
    if (i == 0) begin
        aux_a = {1'b0, 1'b0, 1'b0};
    end else begin
        // Calcula el ángulo correspondiente a una iteración determinada.
        a = atan32(i-1);
        a = a << 2;
        a[31:30] = z[W+G-1:W+G-2];
        a = {a[31], a[29:0]};
    end
end
endmodule

endmodule
