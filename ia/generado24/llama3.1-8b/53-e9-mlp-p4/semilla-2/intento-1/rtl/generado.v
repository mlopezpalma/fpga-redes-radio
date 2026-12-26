// mlp_p4.v

module mlp_p4 (
    input clk,
    input rst,
    input ent_val,
    input [63:0] ent_dato, // 8 píxeles (el 8m+k en el byte k)
    output listo,
    output val_sal,
    output reg [3:0] clase,
    output reg signed [31:0] punt
);

// Importar la red de 53a
import "D:/Ejercicios/53-e9-mlp-p4/hdl/53a-mlp-mnist/modelo.py";

// Definir los pesos y bias
parameter P = 4;
parameter N0 = 28*28; // Entradas
parameter N1 = 128;   // Neuronas en la primera capa oculta
parameter N2 = 10;    // Salida

wire [31:0] w1[P-1:0]; // Pesos de la primera capa
wire [31:0] w2[P-1:0]; // Pesos de la segunda capa
wire [31:0] b1;        // Bias de la primera capa
wire [31:0] b2;        // Bias de la segunda capa

// Instanciar la red de 53a
mlp_mnist mlp (
    .clk(clk),
    .rst(rst),
    .ent_val(ent_val),
    .ent_dato(ent_dato),
    .w1(w1),
    .w2(w2),
    .b1(b1),
    .b2(b2)
);

// Registros para almacenar la salida
reg [31:0] suma[P-1:0];
reg [31:0] producto[P-1:0];

always @(posedge clk) begin
    if (rst) begin
        listo <= 0;
        val_sal <= 0;
        clase <= 4'd0;
        punt <= 32'd0;
    end else begin
        // Cargar los pesos y bias
        for (int i = 0; i < P-1; i++) begin
            w1[i] <= mlp.w1[i];
            w2[i] <= mlp.w2[i];
        end
        b1 <= mlp.b1;
        b2 <= mlp.b2;

        // Realizar la inferencia
        for (int i = 0; i < P-1; i++) begin
            suma[i] <= ent_dato[31+i*32:24+i*32];
            producto[i] <= w1[i]*suma[i];
        end

        // Calcular la salida de la primera capa oculta
        for (int i = 0; i < P-1; i++) begin
            mlp.punt <= mlp.punt + producto[i];
        end

        // Calcular la salida de la segunda capa oculta
        punt <= mlp.punt;

        // Calcular la salida final
        if (mlp.val_sal) begin
            listo <= 1;
            val_sal <= 1;
            clase <= mlp.clase;
        end else begin
            listo <= 0;
            val_sal <= 0;
            clase <= 4'd0;
        end
    end
end

endmodule
