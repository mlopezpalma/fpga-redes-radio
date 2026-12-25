module mlp_p4 (
    input clk,
    input rst,
    input ent_val,
    input [63:0] ent_dato,
    output listo,
    output val_sal,
    output [3:0] clase,
    output [31:0] punt
);

// Parámetros de la red
parameter N0 = 784;
parameter N1 = 120;
parameter N2 = 84;

// Peso y bias por palabra (P=4)
wire [31:0] w1_hex [N1*4-1:0];
wire [31:0] w2_hex [N2*4-1:0];
wire [31:0] b1_hex [N1*4-1:0];
wire [31:0] b2_hex [N2*4-1:0];

// Variables de trabajo
reg [31:0] x0, x1, x2;
reg [31:0] y0, y1, y2;
reg [31:0] z0, z1, z2;
wire [31:0] w1 [N1-1:0];
wire [31:0] w2 [N2-1:0];
wire [31:0] b1 [N1-1:0];
wire [31:0] b2 [N2-1:0];

// Función para cargar pesos y bias
initial begin
    $readmemh("w1.hex", w1);
    $readmemh("w2.hex", w2);
    $readmemh("b1.hex", b1);
    $readmemh("b2.hex", b2);
end

// Función para la inferencia
always @(posedge clk or posedge rst) begin
    if (rst) begin
        listo <= 0;
        val_sal <= 0;
        clase <= 4'b0000;
        punt <= 32'd0;
    end else if (ent_val) begin
        // Capa 1
        x0 = ent_dato[63:56] * w1[0];
        y0 = ent_dato[55:48] * w1[1];
        z0 = ent_dato[47:40] * w1[2];
        x1 = ent_dato[39:32] * w1[3];
        y1 = ent_dato[31:24] * w1[4];
        z1 = ent_dato[23:16] * w1[5];
        x2 = ent_dato[15:8]  * w1[6];
        y2 = ent_dato[7:0]   * w1[7];

        // Capa 2
        x0 += b1[0];
        y0 += b1[1];
        z0 += b1[2];
        x1 += b1[3];
        y1 += b1[4];
        z1 += b1[5];
        x2 += b1[6];
        y2 += b1[7];

        // Capa 3
        x0 = x0 * w2[0] + y0 * w2[1] + z0 * w2[2] + b2[0];
        y0 = x1 * w2[3] + y1 * w2[4] + z1 * w2[5] + b2[1];
        z0 = x2 * w2[6] + y2 * w2[7] + b2[2];

        // Clase
        if (x0 > y0 && x0 > z0) begin
            clase <= 4'd0;
        end else if (y0 > z0) begin
            clase <= 4'd1;
        end else begin
            clase <= 4'd2;
        end

        // Puntaje
        punt = {x0, y0, z0};

        listo <= 1;
    end
end

endmodule
