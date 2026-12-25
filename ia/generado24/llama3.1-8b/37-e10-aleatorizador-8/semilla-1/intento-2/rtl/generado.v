module aleatorizador8(
    input  clk,
    input  rst_n, // alto (no negativo)
    input  carga,
    input [6:0] semilla,
    input  autosinc,
    input  deshacer,
    output logic x_val,
    output [7:0] x,
    output [7:0] y
);

logic [7:0] r;
logic t;

// Modos
typedef enum logic [2:0] {
    ADITIVO,
    AUTOSINC,
    DESHACER
} modo_t;

logic [2:0] mode;

always_comb begin
    case (mode)
        ADITIVO: begin
            t = ((r >> 3) ^ (r >> 6)) & 1;
        end
        AUTOSINC: begin
            t = x_val; // y_val && !carga del ciclo anterior
        end
        DESHACER: begin
            t = deshacer ? 1'b0 : ((r >> 3) ^ (r >> 6)) & 1;
        end
    endcase
end

// Paso de un bit
logic y_next;

always_ff @(posedge clk) begin
    if (rst_n == 1'b0) begin
        r <= semilla;
        x_val <= 1'b0;
    end else begin
        // Paso de un bit
        r <= {r[6], t, r[5:0]};
        y_next <= (x_val ^ t);
        
        // Modos autosincronizado y deshacer
        if (mode == AUTOSINC || mode == DESHACER) begin
            x_val <= y_val;
        end
        
        // Valor de x para el siguiente ciclo
        if (carga) begin
            x_val <= 1'b1;
        end else begin
            x_val <= y_val;
        end
    end
end

// Repetir ocho veces el paso de un bit
generate
for (genvar i = 0; i < 8; ++i) begin : BIT
    logic y_bit;

    assign y[i] = y_bit;
    
    always_comb begin
        // Paso de un bit
        {r[6], t, r[5:0]} = {r[7], t, r[6:0]};
        y_bit = (x_val ^ t);
        
        // Modos autosincronizado y deshacer
        if (mode == AUTOSINC || mode == DESHACER) begin
            x_val <= y_val;
        end
        
        // Valor de x para el siguiente ciclo
        if (carga) begin
            x_val <= 1'b1;
        end else begin
            x_val <= y_val;
        end
    end
    
    always_ff @(posedge clk) begin
        if (rst_n == 1'b0) begin
            r[7] <= semilla[6];
        end else begin
            // Actualizar valores de salida
            y_bit <= (x_val ^ t);
            
            // Valor de x para el siguiente ciclo
            if (carga) begin
                x_val <= 1'b1;
            end else begin
                x_val <= y_val;
            end
        end
    end
endgenerate

// Inicializar modo en ADITIVO
always_ff @(posedge clk) begin
    if (rst_n == 1'b0) begin
        mode <= 'd3; // ADITIVO
    end else begin
        case (semilla[7:6])
            2'h02: mode <= 'd0; // AUTOSINC
            default: mode <= 'd3; // ADITIVO
        endcase
    end
end

// Entrada del modo aditivo
logic entrada;

always_comb begin
    case (mode)
        ADITIVO: entrada = t;
        AUTOSINC: entrada = x_val; // y_val && !carga del ciclo anterior
        DESHACER: entrada = deshaker ? 1'b0 : ((r >> 3) ^ (r >> 6)) & 1;
    endcase
end

// Inicializar entrada en modo aditivo
always_ff @(posedge clk) begin
    if (rst_n == 1'b0) begin
        entrada <= 'd0;
    end else begin
        entrada <= ((r >> 3) ^ (r >> 6)) & 1;
    end
end

// Valor de y del ciclo anterior
logic y_val;

always_ff @(posedge clk) begin
    if (rst_n == 1'b0) begin
        y <= 'd0;
        y_val <= 'd0;
    end else begin
        // Actualizar valores de salida
        y <= {y_next, 1'b0};
        
        // Valor de y del ciclo anterior
        y_val <= y_next;
    end
end

endmodule
