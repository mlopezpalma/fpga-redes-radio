module cnn_rapida (
    input wire clk,
    input wire rst,
    input wire val_e,
    input wire [7:0] sof_e,
    input wire [7:0] pix_e,
    output reg c1_val,
    output reg p1_val,
    output reg c2_val,
    output reg val_s,
    output reg [7:0] sof_s,
    output reg [31:0] c1_pix,
    output reg [31:0] p1_pix,
    output reg [63:0] c2_pix,
    output reg [63:0] pix_s
);
    // Parámetros de la CNN
    parameter ANCHO = 28;
    parameter CI = 4;
    parameter CO = 8;
    parameter PI = 2;
    parameter PO = 2;

    wire [7:0] c1_in[PI-1:0];
    reg [31:0] c1_out[PO-1:0];
    wire [7:0] p1_in[PI-1:0];
    reg [31:0] p1_out[PO-1:0];
    wire [63:0] c2_in[PO-1:0];
    reg [63:0] c2_out[PO-1:0];

    // Conecta los píxeles de entrada a la primera capa
    assign c1_in[0] = pix_e;
    assign p1_in[0] = pix_e;

    // Instancia la primera convolución
    conv3x3 #(.ANCHO(ANCHO), .CI(CI), .CO(CO)) conv1 (
        .clk(clk),
        .rst(rst),
        .val(val_e),
        .sof(sof_e[0]),
        .pix(pix_e),
        .c1_val(c1_val),
        .p1_val(p1_val),
        .c1_in(c1_in),
        .p1_in(p1_in),
        .c1_out(c1_out),
        .p1_out(p1_out
    );

    // Corrige la declaración de c1_out
    assign c1_out = {c1_out};

    // Instancia la segunda convolución
    genconv2d #(.ANCHO(ANCHO), .CI(CI), .CO(CO)) conv2 (
        .clk(clk),
        .rst(rst),
        .val(c1_val | p1_val),
        .sof({c1_out[0][7], c1_out[1][7]} & {p1_out[0][7], p1_out[1][7]}),
        .pix({{c1_out, 32'd0}, {{p1_out, 32}'d0}}), // Ajustar tamaño según necesario
        .c2_val(c2_val),
        .c2_in(c1_out | p1_out),
        .c2_out(c2_out)
    );

    // Instancia la segunda convolución
    maxpool2 #(.ANCHO(ANCHO), .CI(CI), .CO(CO)) pool (
        .clk(clk),
        .rst(rst),
        .val(c2_val),
        .sof({c2_out[0][7], c2_out[1][7]}),
        .pix(c2_out),
        .val_s(val_s),
        .sof_s(sof_s),
        .pix_s(pix_s)
    );

endmodule
