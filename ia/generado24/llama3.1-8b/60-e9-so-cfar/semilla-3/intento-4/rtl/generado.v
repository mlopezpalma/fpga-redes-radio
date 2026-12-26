module cfar_so (
    input clk,
    input rst,
    input [WP-1:0] ent_pot,
    input [WP-1:0] ent_val,
    input [WP-1:0] ent_k,
    output reg det_val,
    output reg det_k,
    output reg det,
    output reg ocupado,
    output reg [C-1:0] ocu_mask
);

// Definición de constantes
parameter N = 128;
parameter WP = 35;
parameter H = 4;
parameter G = 2;
parameter FT = 8;
parameter WT = 12; // Cambio aquí
parameter TQ = 87;
parameter KMIN = 1;
parameter KMAX = 63;
parameter CB = 4;
parameter C = 15;

// Registros
reg [WP-1:0] z_izq, z_der;
reg [WT-1:0] y;
reg [CB-1:0] ocupado_reg;

initial begin
    // Inicialización de los registros
    z_izq = 'h00000000;
    z_der = 'h00000000;
    y = 'h00000000;
    ocupado_reg = 'h0000;
end

// Procesos
always @(posedge clk) begin
    if (rst) begin
        // Reset sincrono
        det_val <= 1'b0;
        det_k <= KMIN;
        det <= 1'b0;
        ocupado <= 1'b0;
        ocu_mask <= 'h0000;
    end else begin
        // Obtención de la suma de las H celdas izquierdas y derechos
        z_izq <= {ent_pot[G-1:H], z_izq[H+:WT-G]};
        z_der <= {z_der[H+:TQ-WT], ent_pot[N-H-N+G-1:N-H]};
        
        // Obtención de la suma de las G celdas izquierdas y derechos
        if (ent_k >= KMIN && ent_k <= KMAX) begin
            z_izq <= {ent_pot[G-1:H], z_izq[H+:WT-G]};
            z_der <= {z_der[H+:TQ-WT], ent_pot[N-H-N+G-1:N-H]};
            
            // Obtención de la suma de las H celdas izquierdas y derechos
            if (ent_k >= KMIN && ent_k <= KMAX) begin
                z_izq <= {ent_pot[G-1:H], z_izq[H+:WT-G]};
                z_der <= {z_der[H+:TQ-WT], ent_pot[N-H-N+G-1:N-H]};
                
                // Obtención de Z = 2·min(Z_izq, Z_der)
                if (z_izq < z_der) begin
                    y <= ent_val << FT;
                end else begin
                    y <= ent_pot[N-H-N+G-1] << FT;
                end
                
                // Comprobación de la condición det = (Y·2^FT > TQ·Z)
                if (y > TQ * z_der) begin
                    det_val <= 1'b1;
                    det_k <= ent_k;
                    det <= 1'b1;
                end else begin
                    det_val <= 1'b0;
                    det_k <= KMIN;
                    det <= 1'b0;
                end
                
                // Actualización del registro de ocupado
                if (ent_k > KMIN && ent_k < KMAX) begin
                    ocupado_reg[K-1:0] <= 'h0001;
                end else begin
                    ocupado_reg[K-1:0] <= 'h0000;
                end
                
                // Actualización del puerto de ocupado
                if (ocupado_reg > 4'hF) begin
                    ocupado <= 1'b1;
                end else begin
                    ocupado <= 1'b0;
                end
                
                // Actualización del registro ocu_mask
                ocu_mask[K-1:0] <= ocupado_reg[K-1:0];
            end
        end
    end
end

// Fin del módulo
endmodule
