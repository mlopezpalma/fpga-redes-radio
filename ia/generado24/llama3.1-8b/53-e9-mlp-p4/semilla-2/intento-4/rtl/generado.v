// mlp_mnist.v

module mlp_mnist (
    input clk,
    input rst,
    input ent_val,
    input [63:0] ent_dato, // 8 píxeles (el 8m+k en el byte k)
    output reg listo,
    output reg val_sal,
    output reg [3:0] clase,
    output reg signed [31:0] punt
);

// Definir los pesos y bias
parameter N0 = 28*28; // Entradas
parameter N1 = 128;   // Neuronas en la primera capa oculta
parameter N2 = 10;    // Salida

reg [31:0] w1[N1-1:0]; // Pesos de la primera capa
reg [31:0] w2[N2-1:0]; // Pesos de la segunda capa
reg [31:0] b1;        // Bias de la primera capa
reg [31:0] b2;        // Bias de la segunda capa

// Registros para almacenar la salida
reg [31:0] suma[N1-1:0];
reg [31:0] producto[N1-1:0];

always @(posedge clk) begin
    if (rst) begin
        listo <= 0;
        val_sal <= 0;
        clase <= 4'd0;
        punt <= 32'd0;
    end else begin
        // Cargar los pesos y bias
        for (int i = 0; i < N1-1; i++) begin
            w1[i] <= {ent_dato[31+i*32:24+i*32], ent_dato[23+i*32:16+i*32]};
        end
        b1 <= {ent_dato[15:8], ent_dato[7:0]};
        for (int i = 0; i < N2-1; i++) begin
            w2[i] <= {ent_dato[31+i*32:24+i*32], ent_dato[23+i*32:16+i*32]};
        end
        b2 <= {ent_dato[15:8], ent_dato[7:0]};

        // Realizar la inferencia
        for (int i = 0; i < N1-1; i++) begin
            suma[i] <= w1[i]*ent_dato;
            producto[i] <= b1+suma[i];
        end

        // Calcular la salida de la primera capa oculta
        punt <= {32'd0, producto[N1-2:0]};
        punt = punt + 32'd1;

        // Calcular la salida final
        if (punt[31]) begin
            listo <= 1;
            val_sal <= 1;
            clase <= punt[30:28];
        end else begin
            listo <= 0;
            val_sal <= 0;
            clase <= 4'd0;
        end
    end
end

endmodule

// mlp_p4.v

module mlp_p4 (
    input clk,
    input rst,
    input ent_val,
    input [63:0] ent_dato, // 8 píxeles (el 8m+k en el byte k)
    output reg listo,
    output reg val_sal,
    output reg [3:0] clase,
    output reg signed [31:0] punt
);

// Definir los pesos y bias
parameter P = 4;
parameter N0 = 28*28; // Entradas
parameter N1 = 128;   // Neuronas en la primera capa oculta
parameter N2 = 10;    // Salida

reg [31:0] w1[P-1:0]; // Pesos de la primera capa
reg [31:0] w2[P-1:0]; // Pesos de la segunda capa
reg [31:0] b1;        // Bias de la primera capa
reg [31:0] b2;        // Bias de la segunda capa

// Instanciar el módulo mlp_mnist
mlp_mnist mlp (
    .clk(clk),
    .rst(rst),
    .ent_val(ent_val),
    .ent_dato(ent_dato)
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
            w1[i] <= {ent_dato[31+i*32:24+i*32], ent_dato[23+i*32:16+i*32]};
        end
        b1 <= {ent_dato[15:8], ent_dato[7:0]};
        for (int i = 0; i < P-1; i++) begin
            w2[i] <= {ent_dato[31+i*32:24+i*32], ent_dato[23+i*32:16+i*32]};
        end
        b2 <= {ent_dato[15:8], ent_dato[7:0]};

        // Realizar la inferencia
        for (int i = 0; i < P-1; i++) begin
            suma[i] <= w1[i]*ent_dato;
            producto[i] <= b1+suma[i];
        end

        // Calcular la salida de la primera capa oculta
        punt <= {32'd0, producto[P-2:0]};
        punt = punt + 32'd1;

        // Calcular la salida final
        if (punt[31]) begin
            listo <= 1;
            val_sal <= 1;
            clase <= punt[30:28];
        end else begin
            listo <= 0;
            val_sal <= 0;
            clase <= 4'd0;
        end

        // Actualizar la salida de mlp
        mlp.listo <= listo;
        mlp.val_sal <= val_sal;
        mlp.clase <= clase;
        mlp.punt <= punt;
    end
end

endmodule
