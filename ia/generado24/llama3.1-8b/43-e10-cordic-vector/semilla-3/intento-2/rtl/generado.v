module cordic_vector #(parameter W = 16, ITER = 16, G = 4)(
    input logic clk,
    input logic rst,
    input signed [W-1:0] x_ent,
    input signed [W-1:0] y_ent,
    output logic val_sal,
    output signed [(W+2)-1:0] x_sal,
    output signed [W-1:0] z_sal
);

// Definición de los módulos internos
module atan32 #(parameter W = 16)(
    input logic clk,
    input signed [31:0] i,
    output logic signed [(W-1):0] a
);
    always_comb begin
        a = {atan({i[15], i[14]}), 8'b00000000};
    end
endmodule

// Definición del módulo CORDIC segmentado en modo vectorización
module cordic_vector #(parameter W = 16, ITER = 16, G = 4)(
    input logic clk,
    input logic rst,
    input signed [W-1:0] x_ent,
    input signed [W-1:0] y_ent,
    output logic val_sal,
    output signed [(W+2)-1:0] x_sal,
    output signed [W-1:0] z_sal
);
    // Definición de los registros internos
    reg signed [W-1:0] x_reg;
    reg signed [W-1:0] y_reg;
    reg signed [(W+2)-1:0] x_sal_reg;
    reg [W-1:0] z_reg;

    // Definición de la ganancia K
    localparam K = 4'd6468; // Cambio de valor para evitar truncamiento

    // Definición del módulo atan32
    atan32 #(.W(W)) atan32_i (
        .clk(clk),
        .i({y_ent[15], y_ent[14]}) // i es el ángulo en radianes
    );

    // Prerrotación de π si x < 0
    always_comb begin
        if (x_ent[15] == 1'b0) begin
            x_reg = -x_ent;
            y_reg = -y_ent;
            z_reg = -(1 << (W+G-1));
        end else begin
            x_reg = x_ent;
            y_reg = y_ent;
            z_reg = 1 << (W+G-1);
        end
    end

    // Ciclo principal del CORDIC
    always @(posedge clk) begin
        if (rst == 1'b1) begin
            val_sal <= 1'b0;
            x_sal <= 0;
            z_sal <= 0;
        end else begin
            for (int i = ITER-1; i >= 0; i--) begin
                // Calculo de a en cada etapa
                atan32_i.a <= {atan({y_reg[15], y_reg[14]}), 8'b00000000};

                // Decisión de la etapa actual
                if (y_reg[15] == 1'b0) begin
                    x_reg <= x_reg - (y_reg >> i);
                    y_reg <= y_reg + (x_reg >> i);
                    z_reg <= z_reg - atan32_i.a;
                end else begin
                    x_reg <= x_reg + (y_reg >> i);
                    y_reg <= y_reg - (x_reg >> i);
                    z_reg <= z_reg + atan32_i.a;
                end

                // Redondeo de la fase (z_reg)
                if (z_reg > 0) begin
                    z_reg <= z_reg - (1 << (W+G-1));
                end else begin
                    z_reg <= z_reg + (1 << (W+G-1));
                end

                // Acumulación de la fase y redondeo de la salida x_sal
                if (z_reg > 0) begin
                    z_sal <= z_reg >> G;
                    z_reg <= z_reg - (1 << G);
                end else begin
                    z_sal <= z_reg >> G;
                end

                // Acumulación de la salida x_sal
                x_sal_reg <= (x_reg + (1 << (G-1))) >> G;

                // Verificación de la validez de la salida
                if (i == 0) begin
                    val_sal <= 1'b1;
                    x_sal <= x_sal_reg;
                    z_sal <= z_sal;
                end
            end
        end
    end

endmodule
