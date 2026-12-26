module biquad_df2t (
    input clk,
    input rst,
    input [W-1:0] x, // Entrada de datos
    input signed [C-1:0] a1, // Coeficiente A1
    input signed [C-1:0] a2, // Coeficiente A2
    input signed [C-1:0] b0, // Coeficiente B0
    input signed [C-1:0] b1, // Coeficiente B1
    input signed [C-1:0] b2, // Coeficiente B2
    input modo, // 0 redondea al más cercano, 1 trunca hacia 0
    input sat, // 1 satura, 0 da la vuelta
    input val_ent, // Entrada de datos válido
    output signed [C-1:0] val_sal, // Salida del acumulador
    output reg [W-1:0] y, // Salida del procesado
    output desb // Desborde (1 si hay desborde)
);

// Definición de parámetros
parameter LATENCIA = 3;

// Registro para almacenar los estados s1 y s2
reg signed [C-1:0] s1, s2;
reg signed [W-1:0] y_reg; // Registros temporales

always @(posedge clk) begin
    if (rst) begin
        // Reset del registro
        s1 <= 'd0;
        s2 <= 'd0;
        y_reg <= 'd0;
    end else if (val_ent) begin
        // Actualización de los estados
        s1 <= {b1, x} - {{a1, s1}};
        s2 <= {b2, x} - {{a2, s2}};
        
        // Actualización del acumulador con el valor de s1
        val_sal <= b0*x + s1;
        
        // Verificar si hay desborde en la salida
        if (s1[C-1]) begin
            desb <= 1'b1;
        end else begin
            desb <= 1'b0;
        end
        
    end
end

// Redondeo o truncado según el modo seleccionado
always @(posedge clk) begin
    if (rst) begin
        // Reset del registro de salida
        y_reg <= 'd0;
    end else if (val_ent) begin
        case (modo)
            1'b0: // Redondear al más cercano
                y_reg <= val_sal + {{C{1'b0}}};
            1'b1: // Truncar hacia 0
                y_reg <= val_sal;
            default:
                $error("Error en la selección del modo");
        endcase
    end
    
    if (modo == 1'b0) begin
        y <= {{W{1'b0}} + y_reg};
    end else begin
        y <= y_reg[C-1:0];
    end
end

// Saturación según el valor de sat
always @(posedge clk) begin
    if (rst) begin
        // Reset del registro de salida
        val_sal <= 'd0;
    end else if (val_ent) begin
        case (sat)
            1'b0: // No saturar
                ;
            1'b1: // Saturar
                val_sal <= {{C{1'b1}}};
            default:
                $error("Error en la selección de sat");
        endcase
    end
end

endmodule
