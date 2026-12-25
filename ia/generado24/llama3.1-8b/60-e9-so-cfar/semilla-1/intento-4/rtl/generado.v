// Módulo del CFAR de 60a con referencia del menor de los lados.
module cfar_so (
    input clk,
    input rst,
    // Entradas para la etapa 1: lectura de valores y potencias.
    input [WP-1:0] ent_pot,
    input [31:0] ent_val, ent_k,
    // Salidas para la etapa 2: detención y ocupación.
    output reg det_val,
    output reg det_k,
    output reg ocu_val,
    output wire [C-1:0] ocu_mask_reg,
    output reg ocupado
);

// Parámetros del CFAR de 60a.
parameter N = 128;
parameter WP = 35;
parameter H = 4;
parameter G = 2;
parameter FT = 8;
parameter WT = 12;
parameter TQ = 87;
parameter KMIN = 1;
parameter KMAX = 63;
parameter CB = 4;
parameter C = 15;

// Registros para la etapa 3: calculo de la detención y ocupación.
reg [N-1:0] Z_izq, Z_der;
reg [WT-1:0] Y;

always @(posedge clk) begin
    if (rst) begin
        // Reset síncrono activo a nivel alto.
        det_val <= 1'b0;
        det_k <= KMIN;
        ocu_val <= 1'b0;
        Z_izq <= 'b0;
        Z_der <= 'b0;
    end else begin
        // Etapa 1: lectura de valores y potencias.
        Y <= ent_val << FT;

        // Etapa 2: calculo de las sumas de las H celdas de cada lado.
        for (int i = 0; i < N; ++i) begin
            if (i >= KMIN && i <= KMAX) begin
                Z_izq[i-KMIN] <= (Z_izq[i-KMIN] + ent_pot[i]) >> G;
                Z_der[i-KMIN] <= (Z_der[i-KMIN] + ent_pot[N-1-i]) >> G;
            end
        end

        // Etapa 3: calculo de la detención y ocupación.
        for (int i = KMIN; i <= KMAX; ++i) begin
            if ((Y >> FT) > TQ * 2 * $min(Z_izq[i-KMIN], Z_der[i-KMIN])) begin
                det_val <= 1'b1;
                det_k <= i;
            end

            // Ocupación.
            ocu_mask_reg[i-KMIN] = (ocu_mask_reg[i-KMIN] + 1) & CB;
            if (ocu_mask_reg[i-KMIN] == CB) begin
                ocupado <= 1'b1;
                ocu_mask_reg[i-KMIN] = 'b0;
            end
        end
    end
end

// Entrada de la potencia del k-ésimo valor.
assign ent_pot[KMAX-N+KMIN] = ent_k;

// Salidas para la etapa 2: detención y ocupación.
always_comb begin
    ocu_val = (det_val) ? 1'b1 : 1'b0;

    if (ocupado) begin
        for (int i = KMIN; i <= KMAX; ++i) begin
            ocu_mask_reg[i-KMIN] = 'b0;
        end
        ocupado = 1'b0;
    end
end

// Asignación de la señal ocu_mask.
assign ocu_mask = ocu_mask_reg;

endmodule
