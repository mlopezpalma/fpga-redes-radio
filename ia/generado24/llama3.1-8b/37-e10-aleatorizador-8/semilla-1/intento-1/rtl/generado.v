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

// Modo aditivo
logic t;

always_comb begin
    case (mode)
        ADITIVO: begin
            t = ((r >> 3) ^ (r >> 6)) & 1;
        end
        AUTOSINC: begin
            t = x_val; // y_val && !carga del ciclo anterior
        end
        DESHACER: begin
            t = deshacer ? entrada : 0;
        end
    endcase
end

// Paso de un bit
logic [7:0] r, y_next;

always_ff @(posedge clk) begin
    if (rst_n == 1'b0) begin
        r <= semilla;
        x_val <= 1'b0;
        entrada <= 0;
    end else begin
        // Paso de un bit
        {r[6], t, r[5:0]} <= {r[7], t, r[6:0]};
        y_next <= (x_val ^ t);
        
        // Modo aditivo
        if (mode == ADITIVO) begin
            entrada <= t;
        end
        
        // Modos autosincronizado y deshacer
        else if (mode == AUTOSINC || mode == DESHACER) begin
            entrada <= x_val;
        end
        
        // Actualizar valores de salida
        x <= {x[7], 1'b0};
        y <= y_next;
        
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
    logic [7:0] r_bit, y_bit;

    assign x[i] = {x[7], 1'b0}[i];
    assign y[i] = y_bit;
    
    always_comb begin
        // Paso de un bit
        {r_bit[6], t, r_bit[5:0]} = {r[7], t, r[6:0]};
        y_bit = (x_val ^ t);
        
        // Modo aditivo
        if (mode == ADITIVO) begin
            entrada = t;
        end
        
        // Modos autosincronizado y deshacer
        else if (mode == AUTOSINC || mode == DESHACER) begin
            entrada = x_val;
        end
    end
    
    always_ff @(posedge clk) begin
        if (rst_n == 1'b0) begin
            r_bit <= semilla;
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
            entrada = t;
        end
        AUTOSINC: begin
            entrada = x_val; // y_val && !carga del ciclo anterior
        end
        DESHACER: begin
            entrada = deshacer ? entrada : 0;
        end
    endcase
end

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

endmodule
