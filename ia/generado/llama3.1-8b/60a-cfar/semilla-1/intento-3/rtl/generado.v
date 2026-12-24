// Módulo con el CFAR de promedio de celdas CA-CFAR
module cfar(
    input  logic clk, rst,
    input  logic [WP-1:0] ent_val, ent_k, ent_pot,
    output logic det_val, det_k,
    output logic ocupado, ocu_mask,

    // Parámetros del CFAR
    parameter N = 128, WP = 35, H = 4, G = 2, FT = 8, WT = 12, TQ = 87,
               KMIN = 1, KMAX = 63, CB = 4, C = 15
);

// RAM para guardar los bins del espectro de potencia acumulada
reg [WP-1:0] ram [N-1:0];

// Instancia la RAM
reg [(CB*C+1)-1:0] ocu_mask_reg;

always @(posedge clk) begin
    if (rst) begin
        // Inicializar la RAM con ceros
        for (int i = 0; i < N; i++) begin
            ram[i] <= '0;
        end
    end else begin
        // Guardar el bin en la RAM
        ram[ent_k] <= ent_pot;

        // Decidir si se detecta un bin
        det_val <= (2**(FT-1) * ram[ent_k] > TQ * sum(ram[(ent_k + {G+1, G+H}) % N]));
        det_k  <= ent_k;
    end
end

// Máscara para los canales 1…C
assign ocupado = ocu_mask_reg[0];

always @(posedge clk) begin
    if (rst) begin
        // Inicializar la máscara con ceros
        ocu_mask <= '0;
    end else begin
        // Actualizar la máscara con el valor de la RAM
        ocu_mask <= |{(CB*C-1){det_val & (1 << {(CB*(det_k/C)-1), CB*det_k, CB*(det_k/C+1)})}};
    end
end

// Suma de los bins en las referencias del bin actual
function [WT-1:0] sum(input [WP-1:0] ram);
    reg [WT-1:0] suma;
    begin
        for (int i = 0; i < H*2+G*2; i++) begin
            suma <= suma + ram[(ent_k + {G+i, G+H}) % N];
        end
        sum <= suma;
    end
end

// Instancia la función sum para el bloque de procesamiento
reg [WT-1:0] sum_reg;

always @(posedge clk) begin
    if (rst) begin
        // Inicializar la suma con ceros
        sum_reg <= '0;
    end else begin
        // Actualizar la suma con los valores de la RAM
        sum_reg <= sum(ram[(ent_k + {G+1, G+H}) % N]);
    end
end

// Asignar el valor de la suma a det_val
assign det_val = (2**(FT-1) * ram[ent_k] > TQ * sum_reg);

// Actualizar ocu_mask_reg con el valor de det_val y ocu_mask
always @(posedge clk) begin
    if (rst) begin
        // Inicializar la máscara con ceros
        ocu_mask_reg <= '0;
    end else begin
        // Actualizar la máscara con el valor de det_val y ocu_mask
        ocu_mask_reg <= |{(CB*C-1){det_val & (1 << {(CB*(det_k/C)-1), CB*det_k, CB*(det_k/C+1)})}};
    end
end

// Asignar el valor de ocu_mask_reg a ocupado y ocu_mask
assign ocupado = ocu_mask_reg[0];
assign ocu_mask = ocu_mask_reg;

endmodule
