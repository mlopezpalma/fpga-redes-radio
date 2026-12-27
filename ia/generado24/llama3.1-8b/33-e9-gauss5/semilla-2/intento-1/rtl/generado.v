module gauss5 #(parameter ANCHO = 160, BPP = 8)(
    input clk,
    input rst_n,
    input val_e,
    input sof_e,
    input [BPP-1:0] pix_e,
    output reg val_s,
    output reg sof_s,
    output [BPP-1:0] pix_s
);

// Memoria de 4 líneas * ANCHO palabras * BPP bits
reg [3*BPP-1:0] memoria [ANCHO-1:0];

// Registros de sumas verticales para la horizontal
reg [8*BPP-1:0] suma_h [5-1:0];

// Registros de sumas verticales para la vertical
reg [4*BPP-1:0] suma_v;

always @(posedge clk) begin
    if (rst_n == 0) begin
        val_s <= 0;
        sof_s <= 0;
        pix_s <= {BPP{1'b0}};
        memoria <= {ANCHO{4{1'b0}}};
        for (int i = 0; i < ANCHO; i++) begin
            memoria[i] <= {pix_e[BPP-1:0], pix_e[BPP-1:0], pix_e[BPP-1:0], pix_e[BPP-1:0]};
        end
    end else if (val_e == 1) begin
        for (int i = 0; i < ANCHO; i++) begin
            memoria[i] <= {pix_e[BPP-1:0], memoria[i][3*BPP-1:BPP]};
        end
    end
end

always @(posedge clk) begin
    if (rst_n == 0) begin
        suma_v <= {4{1'b0}};
    end else if (val_e == 1) begin
        for (int i = 0; i < ANCHO; i++) begin
            for (int j = 0; j < 5; j++) begin
                suma_v[BPP-1:0] <= {suma_v[BPP-1:0], memoria[i][3*BPP+j*BPP:BPP]};
            end
        end
    end else if (val_e == 2) begin
        for (int i = 0; i < ANCHO; i++) begin
            for (int j = 0; j < 5; j++) begin
                suma_v[BPP-1:0] <= {suma_v[BPP-1:0], memoria[i][3*BPP+j*BPP:BPP]};
            end
        end
    end else if (val_e == 3) begin
        for (int i = 0; i < ANCHO; i++) begin
            for (int j = 0; j < 5; j++) begin
                suma_v[BPP-1:0] <= {suma_v[BPP-1:0], memoria[i][3*BPP+j*BPP:BPP]};
            end
        end
    end else if (val_e == 4) begin
        for (int i = 0; i < ANCHO; i++) begin
            suma_h[0] <= {suma_v[BPP-1:0], suma_v[BPP-1:0], suma_v[BPP-1:0], suma_v[BPP-1:0]};
            suma_h[1] <= {suma_v[BPP-1:0], suma_v[BPP-1:0], suma_v[BPP-1:0], suma_v[BPP-1:0]};
            suma_h[2] <= {suma_v[BPP-1:0], suma_v[BPP-1:0], suma_v[BPP-1:0], suma_v[BPP-1:0]};
            suma_h[3] <= {suma_v[BPP-1:0], suma_v[BPP-1:0], suma_v[BPP-1:0], suma_v[BPP-1:0]};
            suma_h[4] <= {suma_v[BPP-1:0], suma_v[BPP-1:0], suma_v[BPP-1:0], suma_v[BPP-1:0]};
        end
    end else if (val_e == 5) begin
        for (int i = 0; i < ANCHO; i++) begin
            suma_h[0] <= {suma_h[0][7*BPP-1:BPP*4], suma_v[BPP-1:0]};
            suma_h[1] <= {suma_h[1][7*BPP-1:BPP*4], suma_v[BPP-1:0]};
            suma_h[2] <= {suma_h[2][7*BPP-1:BPP*4], suma_v[BPP-1:0]};
            suma_h[3] <= {suma_h[3][7*BPP-1:BPP*4], suma_v[BPP-1:0]};
            suma_h[4] <= {suma_h[4][7*BPP-1:BPP*4], suma_v[BPP-1:0]};
        end
    end else if (val_e == 6) begin
        for (int i = 0; i < ANCHO; i++) begin
            suma_h[0] <= {suma_h[0][7*BPP-1:BPP*4], suma_v[BPP-1:0]};
            suma_h[1] <= {suma_h[1][7*BPP-1:BPP*4], suma_v[BPP-1:0]};
            suma_h[2] <= {suma_h[2][7*BPP-1:BPP*4], suma_v[BPP-1:0]};
            suma_h[3] <= {suma_h[3][7*BPP-1:BPP*4], suma_v[BPP-1:0]};
            suma_h[4] <= {suma_h[4][7*BPP-1:BPP*4], suma_v[BPP-1:0]};
        end
    end else if (val_e == 7) begin
        for (int i = 0; i < ANCHO; i++) begin
            suma_h[0] <= {suma_h[0][7*BPP-1:BPP*4], suma_v[BPP-1:0]};
            suma_h[1] <= {suma_h[1][7*BPP-1:BPP*4], suma_v[BPP-1:0]};
            suma_h[2] <= {suma_h[2][7*BPP-1:BPP*4], suma_v[BPP-1:0]};
            suma_h[3] <= {suma_h[3][7*BPP-1:BPP*4], suma_v[BPP-1:0]};
            suma_h[4] <= {suma_h[4][7*BPP-1:BPP*4], suma_v[BPP-1:0]};
        end
    end else if (val_e == 8) begin
        for (int i = 0; i < ANCHO; i++) begin
            pix_s[BPP-1:0] <= {suma_h[0][3*BPP+4*BPP-1:BPP*4], suma_h[1][3*BPP+4*BPP-1:BPP*4],
                suma_h[2][3*BPP+4*BPP-1:BPP*4], suma_h[3][3*BPP+4*BPP-1:BPP*4]};
            val_s <= 1;
        end
    end else if (val_e == 9) begin
        sof_s <= 1;
    end
end

// Redondeo al más cercano
always @(posedge clk) begin
    if (rst_n == 0) begin
        pix_s[BPP-1:0] <= {BPP{1'b0}};
    end else if (val_e == 8) begin
        for (int i = 0; i < ANCHO; i++) begin
            pix_s[BPP-1:0] <= {(pix_s[BPP-1:0][3*BPP+4*BPP-1:BPP*4] + suma_h[0][3*BPP+4*BPP-1:BPP*4]) >> 8,
                (pix_s[BPP-1:0][3*BPP+4*BPP-1:BPP*4] + suma_h[1][3*BPP+4*BPP-1:BPP*4]) >> 8,
                (pix_s[BPP-1:0][3*BPP+4*BPP-1:BPP*4] + suma_h[2][3*BPP+4*BPP-1:BPP*4]) >> 8,
                (pix_s[BPP-1:0][3*BPP+4*BPP-1:BPP*4] + suma_h[3][3*BPP+4*BPP-1:BPP*4]) >> 8};
        end
    end
end

endmodule
