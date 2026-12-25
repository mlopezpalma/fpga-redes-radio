module mlp_margen #(parameter N0=784, N1=32, N2=10, P=8, parameter WA=32) (
    input wire clk,
    input wire rst,
    input wire ent_val,
    input wire [63:0] ent_dato,
    output reg listo,
    output reg [P-1:0] val_sal,
    output reg [3:0] clase,
    output reg [WA-1:0] punt,
    output reg [3:0] clase2,
    output reg [WA-1:15] margen
);
    localparam N0P = N0 + 1;
    localparam N1P = N1 + 1;

    wire [N0P-1:0] dato_in[N0P-1:0];
    wire [N1P-1:0] z0[N1P-1:0];
    wire [N2P-1:0] z1[N2P-1:0];

    assign dato_in[0] = {1'b0, ent_dato};
    assign dato_in[1:N0] = ent_dato;

    // Red neuronal
    mlp_layer #(.N(N0), .M(N1)) layer0 (
        .clk(clk),
        .rst(rst),
        .ent_val(ent_val),
        .ent_dato(dato_in),
        .listo(listo),
        .val_sal(val_sal[7:0]),
        .clase(clase[2:0]),
        .punt(punt)
    );

    mlp_layer #(.N(N1), .M(N2)) layer1 (
        .clk(clk),
        .rst(rst),
        .ent_val(listo),
        .ent_dato(z0),
        .listo(listo),
        .val_sal(val_sal[8:15]),
        .clase(clase[3]),
        .punt(punt)
    );

    // Calcular la segunda clase y el margen
    reg [3:0] clase2_reg;
    reg [WA-1:0] margen_reg;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            clase2_reg <= 4'b0000;
            margen_reg <= {WA{1'b0}};
        end else if (listo && ent_val) begin
            reg [3:0] idx_max, idx_sec_max;
            reg [WA-1:0] val_max, val_sec_max;

            // Inicializar variables para el bucle
            for (genvar i = 0; i < N2; i = i + 1) begin : loop_z1
                if (z1[i][N2P-1]) begin // Si el logit es mayor que cero
                    if ((val_max == 0 || z1[i][WA-1:0] > val_max)) begin
                        idx_sec_max = idx_max;
                        val_sec_max = val_max;
                        idx_max = i;
                        val_max = z1[i][WA-1:0];
                    end else if (z1[i][WA-1:0] > val_sec_max) begin
                        idx_sec_max = i;
                        val_sec_max = z1[i][WA-1:0];
                    end
                end
            end

            // Asignar resultados
            clase2_reg <= idx_sec_max;
            margen_reg <= {WA{1'b0}};
            if (val_max != 0 && val_sec_max != 0) begin
                margen_reg = val_max - val_sec_max;
            end
        end
    end

    assign clase2 = clase2_reg;
    assign margen = margen_reg;

endmodule
