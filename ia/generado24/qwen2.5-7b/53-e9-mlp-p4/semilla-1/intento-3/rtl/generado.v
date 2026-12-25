module mlp_p4 (
    input clk,
    input rst,
    input ent_val,
    input [63:0] ent_dato,
    output reg listo,
    output reg val_sal,
    output reg [3:0] clase,
    output reg [31:0] punt
);

// Parámetros de la red
parameter N0 = 784;
parameter N1 = 120;
parameter N2 = 84;

// Peso y bias por palabra (P=4)
reg [31:0] w1_hex [N1*4-1:0];
reg [31:0] w2_hex [N2*4-1:0];
reg [31:0] b1_hex [N1*4-1:0];
reg [31:0] b2_hex [N2*4-1:0];

// Variables de trabajo
reg [31:0] x0, x1, x2;
reg [31:0] y0, y1, y2;
reg [31:0] z0, z1, z2;

// Función para cargar pesos y bias
initial begin
    $readmemh("w1.hex", w1_hex);
    $readmemh("w2.hex", w2_hex);
    $readmemh("b1.hex", b1_hex);
    $readmemh("b2.hex", b2_hex);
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
        x0 = ent_dato[63:56] * w1_hex[0];
        y0 = ent_dato[55:48] * w1_hex[1];
        z0 = ent_dato[47:40] * w1_hex[2];
        x1 = ent_dato[39:32] * w1_hex[3];
        y1 = ent_dato[31:24] * w1_hex[4];
        z1 = ent_dato[23:16] * w1_hex[5];
        x2 = ent_dato[15:8]  * w1_hex[6];
        y2 = ent_dato[7:0]   * w1_hex[7];

        // Capa 2
        x0 += b1_hex[0];
        y0 += b1_hex[1];
        z0 += b1_hex[2];
        x1 += b1_hex[3];
        y1 += b1_hex[4];
        z1 += b1_hex[5];
        x2 += b1_hex[6];
        y2 += b1_hex[7];

        // Capa 3
        x0 = x0 * w2_hex[0] + y0 * w2_hex[1] + z0 * w2_hex[2] + b2_hex[0];
        y0 = x1 * w2_hex[3] + y1 * w2_hex[4] + z1 * w2_hex[5] + b2_hex[1];
        z0 = x2 * w2_hex[6] + y2 * w2_hex[7] + b2_hex[2];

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
        val_sal <= 1;  // Asumimos que val_sal es siempre 1 cuando listo está activado
    end else begin
        listo <= 0;
        val_sal <= 0;
    end
end

endmodule
