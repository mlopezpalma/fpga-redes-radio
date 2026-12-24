module cfar(
    input  logic clk,
    input  logic rst,
    output logic det_val,
    output logic [15:0] det_k,
    output logic [WP-1:0] det,
    output logic ocu_val,
    output logic [(CB*16)-1:0] ocupado
);

parameter N = 128;
parameter WP = 35;
parameter H = 4;
parameter G = 2;
parameter FT = 8;
parameter TQ = 87;
parameter KMIN = 1;
parameter KMAX = 63;
parameter CB = 4;
parameter C = 15;

reg [N-1:0] ent_val;
reg [(KMAX-KMIN+1):0] ent_k;
reg [WP-1:0] ent_pot;

reg [(2*H+1)*(KMAX-KMIN+1)-1:0] Z;
reg [(FT+TQ):0] Y;
reg [(CB*16)-1:0] ocupado_reg;

always @(posedge clk) begin
    if (rst)
        ent_val <= 0;
    else begin
        if (ent_val == N-1)
            // leer la celda y sus 2H referencias
            for (int i = KMIN; i <= KMAX; i++) begin
                int k = ent_k[i];
                Z[(i-KMIN)*((2*H+1))+k] = ent_pot[k];
                for (int j = G+1; j <= G+H; j++) begin
                    int r = (k+j) % N;
                    Z[(KMAX-KMIN+1)*(2*H+1)+i+(r-KMIN)*((2*H+1))+r] = ent_pot[r];
                end
            end

        // calcular det y ocupado
        if (ent_val == N-1)
            begin
                Y = 0;
                for (int i = KMIN; i <= KMAX; i++)
                    Y = {Y, ent_pot[ent_k[i]]};
                Y = Y >> FT;
                Z = 0;
                for (int i = KMIN; i <= KMAX; i++) begin
                    int k = ent_k[i];
                    Z[(i-KMIN)*((2*H+1))+k] = {Z[((i-KMIN)*((2*H+1))+k)], 0};
                    for (int j = G+1; j <= G+H; j++) begin
                        int r = (k+j) % N;
                        Z[(KMAX-KMIN+1)*(2*H+1)+i+(r-KMIN)*((2*H+1))+r] = {Z[((KMAX-KMIN+1)*(2*H+1)+i+(r-KMIN)*((2*H+1))+r)], 0};
                    end
                end

                // calcular det
                for (int i = KMIN; i <= KMAX; i++)
                    if ((Y >> (FT+TQ)) > Z[(i-KMIN)*((2*H+1))+ent_k[i]])
                        ocupado_reg |= {ocupado_reg, 1'b1};
                    else
                        ocupado_reg |= {ocupado_reg, 1'b0};

                // calcular ocupado
                for (int c = 1; c <= C; c++)
                    if ((c-1)*CB < i && i < c*CB)
                        begin
                            int k = ent_k[i];
                            if (k == CB*c - 1 || k == CB*c || k == CB*c + 1)
                                ocupado_reg |= {ocupado_reg, 1'b1};
                        end
            end

        // actualizar registro de det y ocupado
        if (ent_val < N-1)
            begin
                Y = 0;
                for (int i = KMIN; i <= KMAX; i++)
                    Y = {Y, ent_pot[ent_k[i]]};
                Y = Y >> FT;
                Z = 0;
                for (int i = KMIN; i <= KMAX; i++) begin
                    int k = ent_k[i];
                    Z[(i-KMIN)*((2*H+1))+k] = {Z[((i-KMIN)*((2*H+1))+k)], 0};
                    for (int j = G+1; j <= G+H; j++) begin
                        int r = (k+j) % N;
                        Z[(KMAX-KMIN+1)*(2*H+1)+i+(r-KMIN)*((2*H+1))+r] = {Z[((KMAX-KMIN+1)*(2*H+1)+i+(r-KMIN)*((2*H+1))+r)], 0};
                    end
                end

                for (int i = KMIN; i <= KMAX; i++)
                    if ((Y >> (FT+TQ)) > Z[(i-KMIN)*((2*H+1))+ent_k[i]])
                        det_reg |= {det_reg, 1'b1};
                    else
                        det_reg |= {det_reg, 1'b0};

                for (int c = 1; c <= C; c++)
                    if ((c-1)*CB < i && i < c*CB)
                        begin
                            int k = ent_k[i];
                            if (k == CB*c - 1 || k == CB*c || k == CB*c + 1)
                                ocupado_reg |= {ocupado_reg, 1'b1};
                        end

                det <= det_reg;
                ocupado <= ocupado_reg;
            end
    end
end

always @(posedge clk) begin
    if (rst)
        ent_val <= 0;
    else
        ent_val <= ent_val + 1;

    if (ent_val == N-1)
        begin
            det_val <= 1'b1;
            ocu_val <= 1'b1;
        end
end

always @(posedge clk) begin
    if (rst)
        ent_k <= 0;
    else
        ent_k <= ent_k + 1;

    if (ent_k == KMAX-KMIN+1)
        ent_k <= 0;
end

always @(posedge clk) begin
    if (rst)
        ent_pot <= 0;
    else
        ent_pot <= {ent_pot, ent_val};
end

endmodule
