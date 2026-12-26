module cnn_rapida (
    input clk,
    input rst,
    input val_e,
    input [7:0] sof_e,
    input [7:0] pix_e,
    output c1_val,
    output p1_val,
    output c2_val,
    output val_s,
    output [7:0] sof_s,
    output [31:0] c1_pix,
    output [31:0] p1_pix,
    output [63:0] c2_pix,
    output [63:0] pix_s
);
    // Parámetros
    parameter ANCHO_C1 = 28;
    parameter ANCHO_P1 = 14;
    parameter ANCHO_C2 = 7;
    parameter CI = 1;
    parameter CO_C1 = 4;
    parameter CO_P1 = 8;
    parameter CO_C2 = 8;
    parameter PI = 2;
    parameter PO = 2;
    parameter F = 8;
    parameter S = 4;

    // Importar módulos
    import "DPI-C" function void conv3x3(input [7:0] pix, output reg [31:0] out);
    import "DPI-C" function void maxpool2(input [63:0] in, output reg [63:0] out);

    // Variables de estado
    reg [ANCHO_C1-1:0] img_c1;
    reg [ANCHO_P1-1:0] img_p1;
    reg [ANCHO_C2-1:0] img_c2;
    wire [31:0] c1_out;
    wire [31:0] p1_out;
    wire [63:0] c2_out;

    // Módulos conv3x3 y maxpool2
    conv3x3 c1_conv (
        .pix(pix_e),
        .out(c1_out)
    );
    maxpool2 c2_max (
        .in(c1_out),
        .out(c2_out)
    );

    // Procesamiento de los píxeles
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            img_c1 <= 0;
            img_p1 <= 0;
            img_c2 <= 0;
            c1_val <= 0;
            p1_val <= 0;
            c2_val <= 0;
        end else begin
            if (val_e && sof_e == 8'b1) begin
                // Cargar imagen en capa 1
                for (integer i = 0; i < PI; i = i + 1) begin
                    img_c1[i*ANCHO_C1 / PI +: ANCHO_C1/PI] <= pix_e;
                end
                c1_val <= 1;
            end else if (c1_val && sof_e == 8'b2) begin
                // Procesar imagen en capa 1 y pasar a capa 2
                for (integer i = 0; i < PO; i = i + 1) begin
                    c1_conv(pix_e[i*ANCHO_C1/PO +: ANCHO_C1/PO]);
                end
                img_p1 <= c1_out;
                p1_val <= 1;
            end else if (p1_val && sof_e == 8'b3) begin
                // Procesar imagen en capa 2 y pasar a salida
                for (integer i = 0; i < PO; i = i + 1) begin
                    c2_max(img_p1[i*ANCHO_P1/PO +: ANCHO_P1/PO]);
                end
                img_c2 <= c2_out;
                c2_val <= 1;
            end else if (c2_val && sof_e == 8'b4) begin
                // Generar salida
                pix_s[63:0] <= img_c2;
                val_s <= 1;
                sof_s <= sof_e - 8'b4;
                c2_val <= 0;
            end else if (val_s && sof_s == 8'b0) begin
                // Resetear valores de salida
                pix_s[63:0] <= 0;
                val_s <= 0;
                sof_s <= 0;
            end
        end
    end
endmodule
