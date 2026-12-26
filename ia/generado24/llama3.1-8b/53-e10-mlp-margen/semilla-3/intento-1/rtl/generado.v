// Red neuronal de 53a con segunda clase y margen
module mlp_margen #(
    parameter N0 = 784,
    parameter N1 = 32,
    parameter N2 = 10,
    parameter P = 8,
    parameter WA = 32
) (
    input clk,
    input rst,
    input ent_val,
    input [63:0] ent_dato,
    output listo,
    output val_sal,
    output reg [3:0] clase,
    output signed [WA-1:0] punt
);

// Módulo de la red neuronal de 53a base
module mlp_mnist #(
    parameter N0 = 784,
    parameter N1 = 32,
    parameter N2 = 10
) (
    input clk,
    input rst,
    input ent_val,
    input [63:0] ent_dato,
    output listo,
    output val_sal,
    output reg [3:0] clase,
    output signed [N2-1:0] z
);

// Módulo de la segunda clase y margen
module margen (
    input clk,
    input rst,
    input [63:0] ent_dato,
    input signed [N2-1:0] z,
    output reg [3:0] clase2,
    output signed [WA-1:0] margen
);

// Módulo de la red neuronal de 53a base
mlp_mnist mlp_mnist_inst (
    .clk(clk),
    .rst(rst),
    .ent_val(ent_val),
    .ent_dato(ent_dato),
    .listo(listo),
    .val_sal(val_sal),
    .clase(clase),
    .z(z)
);

// Módulo de la segunda clase y margen
margen margen_inst (
    .clk(clk),
    .rst(rst),
    .ent_dato(ent_dato),
    .z(z),
    .clase2(clase2),
    .margen(margen)
);

// Sincronización de la salida del módulo de la segunda clase y margen
reg [3:0] clase2_reg;
always @(posedge clk)
    if (rst)
        clase2_reg <= 0;
    else if (ent_val)
        clase2_reg <= margen_inst.clase2;

// Sincronización de la salida del módulo de la red neuronal de 53a base
signed [N2-1:0] z_reg;
always @(posedge clk)
    if (rst)
        z_reg <= 0;
    else if (ent_val)
        z_reg <= mlp_mnist_inst.z;

// Sincronización de la salida del módulo de la segunda clase y margen
signed [WA-1:0] margen_reg;
always @(posedge clk)
    if (rst)
        margen_reg <= 0;
    else if (ent_val)
        margen_reg <= margen_inst.margen;

// Combinación lógica para calcular la segunda clase y el margen
reg [3:0] orden[16];
always @(posedge clk)
    if (rst)
        orden <= 0;
    else if (ent_val) begin
        orden <= {orden[15:1], 0};
        for (int i = 0; i < N2; i++)
            if (z_reg[i] > z_reg[orden[0]])
                orden[0] = i;
        clase2_reg <= orden[0];
    end

reg [WA-1:0] margen_reg_calc;
always @(posedge clk)
    if (rst)
        margen_reg_calc <= 0;
    else if (ent_val)
        margen_reg_calc <= z_reg[clase2_reg] - z_reg[margen_inst.clase2];

// Sincronización de las salidas
assign listo = mlp_mnist_inst.listo & ent_val;
assign val_sal = mlp_mnist_inst.val_sal & ent_val;
assign clase = clase2_reg;
assign punt = margen_reg_calc;

endmodule

// Módulo de la segunda clase y margen
module margen (
    input clk,
    input rst,
    input [63:0] ent_dato,
    input signed [N2-1:0] z,
    output reg [3:0] clase2,
    output signed [WA-1:0] margen
);

// Combinación lógica para calcular la segunda clase y el margen
reg [3:0] orden[16];
always @(posedge clk)
    if (rst)
        orden <= 0;
    else if (ent_val) begin
        orden <= {orden[15:1], 0};
        for (int i = 0; i < N2; i++)
            if (z[i] > z[orden[0]])
                orden[0] = i;
        clase2 <= orden[0];
    end

reg [WA-1:0] margen_calc;
always @(posedge clk)
    if (rst)
        margen_calc <= 0;
    else if (ent_val)
        margen_calc <= z[clase2] - z[margen_inst.clase2];

// Sincronización de las salidas
assign clase2 = orden[0];
assign margen = margen_calc;

endmodule

endmodule
