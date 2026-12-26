// Módulo cnn_rapida: extractor CNN con conv2 desenrollada a PI = PO = 2
module cnn_rapida(
    input clk,
    input rst,
    input val_e,
    input sof_e,
    input [7:0] pix_e,

    output c1_val,
    output p1_val,
    output c2_val,
    output val_s,
    output sof_s,

    output reg [31:0] c1_pix,
    output reg [31:0] p1_pix,
    output reg [63:0] c2_pix,
    output reg [63:0] pix_s
);

// Conv3x3 de 55a (con conv2 desenrollada a PI = PO = 2)
conv3x3 conv3_55a(
    .clk(clk),
    .rst(rst),
    .val_e(val_e),
    .sof_e(sof_e),
    .pix_e(pix_e),

    .c1_val(c1_val),
    .p1_val(p1_val),
    .c2_val(c2_val),
    .val_s(val_s),
    .sof_s(sof_s),

    .c1_pix(c1_pix),
    .p1_pix(p1_pix),
    .c2_pix(c2_pix),
    .pix_s(pix_s)
);

// Ventana3x3 de 33a
ventana3x3 ventana_33a(
    .clk(clk),
    .rst(rst),
    .val_e(val_e),
    .sof_e(sof_e),
    .pix_e(pix_e),

    .c1_pix(c1_pix),
    .p1_pix(p1_pix)
);

// Maxpool2 de 55a
maxpool2 maxpool_55a(
    .clk(clk),
    .rst(rst),
    .val_e(val_e),
    .sof_e(sof_e),
    .pix_s(pix_s),

    .c2_val(c2_val),
    .val_s(val_s)
);

// Tablas de conv2 con modelo.py
reg [7:0] c2_weights[8];
reg [23:0] c2_bias;

initial begin
    // Carga las tablas de conv2 con modelo.py
    for (int i = 0; i < 8; i++) begin
        c2_weights[i] = {pix_e[7], pix_e[6], pix_e[5], pix_e[4],
                         pix_e[3], pix_e[2], pix_e[1], pix_e[0]};
    end

    c2_bias = {pix_s[63], pix_s[62], pix_s[61], pix_s[60],
               pix_s[59], pix_s[58], pix_s[57], pix_s[56],
               pix_s[55], pix_s[54], pix_s[53], pix_s[52],
               pix_s[51], pix_s[50], pix_s[49], pix_s[48]};
end

// Comparación bit a bit con el modelo
always @(posedge clk) begin
    if (rst)
        c1_val <= 0;
    else
        c1_val <= conv3_55a.c1_val;

    if (rst)
        p1_val <= 0;
    else
        p1_val <= conv3_55a.p1_val;

    if (rst)
        c2_val <= 0;
    else
        c2_val <= maxpool_55a.c2_val;

    if (rst)
        val_s <= 0;
    else
        val_s <= maxpool_55a.val_s;

    if (rst)
        sof_s <= 0;
    else
        sof_s <= conv3_55a.sof_s;

    c1_pix <= conv3_55a.c1_pix;
    p1_pix <= conv3_55a.p1_pix;
    c2_pix <= maxpool_55a.c2_pix;
    pix_s <= maxpool_55a.pix_s;
end

// Modelo.py
reg [7:0] c2_weights_model[8];
reg [23:0] c2_bias_model;

initial begin
    // Carga las tablas de conv2 con modelo.py
    for (int i = 0; i < 8; i++) begin
        c2_weights_model[i] = {pix_e[7], pix_e[6], pix_e[5], pix_e[4],
                                pix_e[3], pix_e[2], pix_e[1], pix_e[0]};
    end

    c2_bias_model = {pix_s[63], pix_s[62], pix_s[61], pix_s[60],
                      pix_s[59], pix_s[58], pix_s[57], pix_s[56],
                      pix_s[55], pix_s[54], pix_s[53], pix_s[52],
                      pix_s[51], pix_s[50], pix_s[49], pix_s[48]};
end

// Comparación bit a bit con el modelo
always @(posedge clk) begin
    if (rst)
        c1_val <= 0;
    else
        c1_val <= conv3_55a.c1_val;

    if (rst)
        p1_val <= 0;
    else
        p1_val <= conv3_55a.p1_val;

    if (rst)
        c2_val <= 0;
    else
        c2_val <= maxpool_55a.c2_val;

    if (rst)
        val_s <= 0;
    else
        val_s <= maxpool_55a.val_s;

    if (rst)
        sof_s <= 0;
    else
        sof_s <= conv3_55a.sof_s;

    c1_pix <= conv3_55a.c1_pix;
    p1_pix <= conv3_55a.p1_pix;
    c2_pix <= maxpool_55a.c2_pix;
    pix_s <= maxpool_55a.pix_s;
end

// Módulo ventana3x3 de 33a
module ventana_33a(
    input clk,
    input rst,
    input val_e,
    input sof_e,
    input [7:0] pix_e,

    output reg [31:0] c1_pix,
    output reg [31:0] p1_pix
);

reg [3:0] c1_weights;
reg [3:0] p1_weights;

initial begin
    // Carga las tablas de conv2 con modelo.py
    c1_weights = {pix_e[7], pix_e[6], pix_e[5], pix_e[4]};
    p1_weights = {pix_e[3], pix_e[2], pix_e[1], pix_e[0]};
end

always @(posedge clk) begin
    if (rst)
        c1_pix <= 32'b000000000000000000000000;
    else
        c1_pix <= c1_weights * pix_e;

    if (rst)
        p1_pix <= 32'b000000000000000000000000;
    else
        p1_pix <= p1_weights * pix_e;
end

// Módulo maxpool2 de 55a
module maxpool_55a(
    input clk,
    input rst,
    input val_e,
    input sof_e,
    input [63:0] pix_s,

    output reg c2_val,
    output val_s
);

reg [7:0] c2_weights;
reg [23:0] c2_bias;

initial begin
    // Carga las tablas de conv2 con modelo.py
    c2_weights = {pix_s[63], pix_s[62], pix_s[61], pix_s[60],
                  pix_s[59], pix_s[58], pix_s[57], pix_s[56]};
    c2_bias = {pix_s[55], pix_s[54], pix_s[53], pix_s[52],
               pix_s[51], pix_s[50], pix_s[49], pix_s[48],
               pix_s[47], pix_s[46], pix_s[45], pix_s[44],
               pix_s[43], pix_s[42], pix_s[41], pix_s[40]};
end

always @(posedge clk) begin
    if (rst)
        c2_val <= 0;
    else
        c2_val <= {c2_weights * pix_s, c2_bias};

    val_s <= 1'b1;
end

// Módulo conv3x3 de 55a (con conv2 desenrollada a PI = PO = 2)
module conv3_55a(
    input clk,
    input rst,
    input val_e,
    input sof_e,
    input [7:0] pix_e,

    output reg c1_val,
    output p1_val,
    output c2_val,
    output val_s,
    output sof_s,

    output reg [31:0] c1_pix,
    output reg [31:0] p1_pix,
    output reg [63:0] c2_pix,
    output reg [63:0] pix_s
);

reg [7:0] c1_weights;
reg [3:0] p1_weights;

initial begin
    // Carga las tablas de conv2 con modelo.py
    c1_weights = {pix_e[7], pix_e[6], pix_e[5], pix_e[4],
                  pix_e[3], pix_e[2], pix_e[1], pix_e[0]};
    p1_weights = {pix_e[3], pix_e[2], pix_e[1], pix_e[0]};
end

always @(posedge clk) begin
    if (rst)
        c1_pix <= 32'b000000000000000000000000;
    else
        c1_pix <= c1_weights * pix_e;

    if (rst)
        p1_pix <= 32'b000000000000000000000000;
    else
        p1_pix <= p1_weights * pix_e;
end

// Módulo conv2 desenrollada a PI = PO = 2
reg [7:0] c2_weights_model[8];
reg [23:0] c2_bias_model;

initial begin
    // Carga las tablas de conv2 con modelo.py
    for (int i = 0; i < 8; i++) begin
        c2_weights_model[i] = {pix_e[7], pix_e[6], pix_e[5], pix_e[4],
                                pix_e[3], pix_e[2], pix_e[1], pix_e[0]};
    end

    c2_bias_model = {pix_s[63], pix_s[62], pix_s[61], pix_s[60],
                      pix_s[59], pix_s[58], pix_s[57], pix_s[56],
                      pix_s[55], pix_s[54], pix_s[53], pix_s[52],
                      pix_s[51], pix_s[50], pix_s[49], pix_s[48]};
end

always @(posedge clk) begin
    if (rst)
        c2_val <= 0;
    else
        c2_val <= {c2_weights_model * pix_s, c2_bias_model};

    val_s <= 1'b1;
    sof_s <= 1'b1;
end
endmodule
