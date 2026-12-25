module sistolico_ocup #(
    parameter N = 4,
    parameter W = 8,
    parameter ACC = 24
) (
    input logic clk,
    input logic rst,
    input logic ent_val,
    input logic [N-1:0] ent_pri,
    input logic ent_ult,
    input wire [N*W-1:0] a_col,
    input wire [N*W-1:0] b_fila,
    output logic sal_val,
    output reg signed [ACC-1:0] c[N*N],
    output reg signed [32-1:0] total,
    output reg signed [32-1:0] utiles
);

// Registros de señalización
reg signed [ACC-1:0] acum;
reg signed [W*W-1:0] producto_actual;

// Registros de estado
reg signed [32-1:0] total_reg;
reg signed [32-1:0] utiles_reg;
reg signed [N-1:0] latencia_reg;
reg signed [N-1:0] ocupacion_reg;

always @(posedge clk) begin
    if (rst) begin
        sal_val <= 1'b0;
        acum <= {ACC{1'b0}};
        producto_actual <= {W*W{1'b0}};
        total_reg <= {32{1'b0}};
        utiles_reg <= {32{1'b0}};
        latencia_reg <= N-1;
        ocupacion_reg <= 0;
    end else if (ent_val) begin
        // Actualizar registros de estado
        total_reg <= total_reg + 1;
        utiles_reg <= ent_pri ? utiles_reg : utiles_reg + 1;

        // Comenzar nuevo flujo
        latencia_reg <= N-1;
        ocupacion_reg <= 0;

        // Calcular producto actual
        producto_actual <= a_col[ent_pri] * b_fila[ent_pri];

        // Actualizar acumulador
        acum <= acum + producto_actual;
    end else if (ent_ult) begin
        // Finalizar flujo actual

        // Calcular ocupación y latencia del PE
        ocupacion_reg <= total_reg - utiles_reg;
        latencia_reg <= total_reg + 2*(N-1);

        // Actualizar salidas
        sal_val <= 1'b1;
        total <= total_reg;
        utiles <= utiles_reg;

        // Reiniciar registros de estado
        total_reg <= {32{1'b0}};
        utiles_reg <= {32{1'b0}};

        // Iniciar nuevo flujo
        latencia_reg <= N-1;
        ocupacion_reg <= 0;
    end else begin
        // Actualizar acumulador y matriz C en cada ciclo
        if (latencia_reg > 0) begin
            latencia_reg <= latencia_reg - 1;

            // Calcular producto actual
            producto_actual <= a_col[ent_pri] * b_fila[ent_pri];

            // Actualizar acumulador
            acum <= acum + producto_actual;
        end else if (latencia_reg == 0) begin
            // Final del flujo actual

            // Calcular ocupación y latencia del PE
            ocupacion_reg <= total_reg - utiles_reg;

            // Actualizar salidas
            sal_val <= 1'b1;
            total <= total_reg;
            utiles <= utiles_reg;

            // Reiniciar registros de estado
            total_reg <= {32{1'b0}};
            utiles_reg <= {32{1'b0}};

            // Iniciar nuevo flujo
            latencia_reg <= N-1;
            ocupacion_reg <= 0;
        end else begin
            // Esperar a que se complete el flujo actual
            sal_val <= 1'b0;

            // Calcular producto actual
            producto_actual <= a_col[ent_pri] * b_fila[ent_pri];

            // Actualizar acumulador
            acum <= acum + producto_actual;
        end

    end
end

// Salidas del módulo
assign c[N*N-1] = acum;

endmodule
