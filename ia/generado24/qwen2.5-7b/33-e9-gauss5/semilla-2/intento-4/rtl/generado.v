module gauss5 #(parameter ANCHO=160, parameter BPP=8) (
    input wire clk,
    input wire rst,
    input wire val_e,
    input wire sof_e,
    input wire [BPP-1:0] pix_e,
    output reg val_s,
    output reg sof_s,
    output reg [BPP-1:0] pix_s
);

    localparam SUMAS_VERTICALES = 5;
    localparam ANCHO_POR_CUATRO = ANCHO * 4;

    // Memoria para almacenar los píxeles
    reg [ANCHO_POR_CUATRO-1:0][3*7:0] memoria; // ANCHO palabras de 4*BPP bits

    wire [ANCHO_POR_CUATRO-1:0][3*7:0] lectura;

    // Sumas verticales
    reg [SUMAS_VERTICALES-1:0][3*7:0] sumas_verticales;

    // Leemos la memoria en una etapa, escribimos en la siguiente
    always_ff @(posedge clk or negedge rst) begin
        if (rst)
            for (integer i = 0; i < ANCHO; i = i + 1)
                memoria[i * 4] <= {3{pix_e}};
        else if (val_e && !sof_e)
            memoria[(sof_e ? 0 : x) * 4] <= {3{pix_e}};
    end

    // Sumamos verticalmente
    generate
        for (integer i = 0; i < ANCHO; i = i + 1) begin: sumas_verticales_gen
            always_ff @(posedge clk or negedge rst) begin
                if (rst)
                    sumas_verticales[i] <= 0;
                else if (!sof_e && val_e && x == i)
                    sumas_verticales[i] <= 0;
                else if (val_e && x >= 4) begin
                    integer r, c;
                    assign lectura = memoria[(x - 4 + r) * ANCHO + y * 4];
                    for (r = 0; r < 5; r = r + 1)
                        for (c = 0; c < 5; c = c + 1)
                            sumas_verticales[i] <= sumas_verticales[i] + G[r] * G[c] * lectura[(r*5+c)*3+7:3*(r*5+c)];
                end
            end
        end
    endgenerate

    // Sumamos horizontalmente y generamos la salida
    reg [SUMAS_VERTICALES-1:0][3*7:0] sumas_horizontales;

    always_ff @(posedge clk or negedge rst) begin
        if (rst)
            sumas_horizontales <= {SUMAS_VERTICALES{4'b0}};
        else if (!sof_e && val_e) begin
            integer y, x;
            for (y = 0; y < SUMAS_VERTICALES; y = y + 1)
                if (x >= 4)
                    sumas_horizontales[y] <= sumas_verticales[x - 4 + y];
        end else if (val_e && x >= 4) begin
            integer y;
            for (y = 0; y < SUMAS_VERTICALES; y = y + 1)
                sumas_horizontales[y] <= sumas_verticales[x - 4 + y];
        end
    end

    // Salida final
    reg [3*7:0] salida;

    always_ff @(posedge clk or negedge rst) begin
        if (rst || !sof_e && val_e)
            salida <= 0;
        else if (val_e && x >= 4 && y >= 4)
            salida <= {128, sumas_horizontales[0][3*7:4]};
    end

    // Generamos la salida
    always_ff @(posedge clk or negedge rst) begin
        if (rst || !sof_e && val_e)
            val_s <= 0;
        else if (val_e && x >= 4 && y >= 4) begin
            pix_s <= salida >> 8;
            val_s <= 1;
            sof_s <= 1;
        end else begin
            pix_s <= 0;
            val_s <= 0;
            sof_s <= 0;
        end
    end

endmodule
