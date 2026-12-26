module mlp_hls4ml (
    input clk,
    input rst,
    input [319:0] x, // 64 píxeles de 5 bits
    input x_valido,
    output reg x_listo,
    output [21*10-1:0] z, // 10 logits con signo, el k en z[21*k +: 21]
    output z_valido
);

wire [319:0] a1; // acumulador para la primera capa de salida

reg [4:0] desp_b1, desp_h, desp_b2, frac_z;
reg [7:0] W1 [16][64], b1 [16];
reg [7:0] W2 [10][16], b2 [10];

initial begin
    $readmemh("pesos.json", W1);
    $readmemh("pesos.json", b1);
    $readmemh("pesos.json", W2);
    $readmemh("pesos.json", b2);
end

always @ (posedge clk) begin
    if (rst) begin
        x_listo <= 0;
        z_valido <= 0;
    end else begin
        // calcular a1 y h
        for (int i = 0; i < 16; i++) begin
            a1[4*i+3:4*i] = W1[i][x[4*i+3:4*i]] + b1[i];
        end
        a1 = a1 >> desp_h;
        // calcular h y z
        for (int j = 0; j < 16; j++) begin
            if (a1[4*j+3:4*j] > 0) begin
                h[j] = a1[4*j+3:4*j];
            end else begin
                h[j] = 0;
            end
        end
        for (int k = 0; k < 10; k++) begin
            z[21*k+20:21*k] = W2[k][h[21*k+20:21*k]] + b2[k];
        end
        // calcular clase y z_valido
        if (x_valido) begin
            x_listo <= 1;
            z_valido <= 1;
            reg [4:0] max_k = 5'd10; // inicializar con el valor máximo
            for (int k = 0; k < 10; k++) begin
                if (z[21*k+20:21*k] > z[21*(k+1)+20:21*(k+1)]) begin
                    max_k = k;
                end
            end
            clase <= max_k;
        end else begin
            x_listo <= 0;
            z_valido <= 0;
        end
    end
end

// desplazamientos y bits
assign desp_b1 = 'h00; // no usado en este diseño
assign desp_h = 'h01; // ReLU: trunca y satura
assign desp_b2 = 'h02; // no usado en este diseño
assign frac_z = 3;

reg [4:0] clase;

endmodule

// Entrada de datos
reg [319:0] x_in;
reg x_valido_in;
wire [21*10-1:0] z_out;
wire z_valido_out;

initial begin
    $monitor("x: %b, x_valido: %b, z: %h, z_valido: %b",
             x_in, x_valido_in, z_out, z_valido_out);
end

// Instanciar el módulo
mlp_hls4ml #(
    .BZ(21)
) inst_mlp (
    .clk(clk),
    .rst(rst),
    .x(x_in),
    .x_valido(x_valido_in),
    .z(z_out),
    .z_valido(z_valido_out)
);

// Entrada de datos
always @ (posedge clk) begin
    if (rst) begin
        x_in <= 0;
        x_valido_in <= 0;
    end else begin
        // cargar datos de prueba
        reg [319:0] pix, y;
        initial begin
            $readmemh("digitos.txt", pix);
            y = pix[0];
        end
        assign x_in = pix[4*64-1:4*64];
        assign x_valido_in = 1'b1;
    end
end

// Salida de datos
always @ (posedge clk) begin
    if (rst) begin
        $finish;
    end else begin
        // verificar la salida del modelo
        if (z_valido_out) begin
            $display("Clase: %d, z: %h", clase, z_out);
            reg [4:0] yp = y[0];
            if (clase == yp) begin
                $display("Exactitud: 1");
            end else begin
                $display("Exactitud: 0");
            end
        end
    end
end

// Reloj de 5 ns
reg [4:0] clk_cnt;
always @ (posedge clk) begin
    clk_cnt <= clk_cnt + 5'd1;
end

initial begin
    // inicializar el reloj a 0
    clk_cnt <= 0;

    // inicializar los reset a alto
    rst <= 1'b1;

    // esperar 10 ciclos de reloj para que se establezcan las señales de reset
    #10;
end

initial begin
    // iniciar el modelo con datos de prueba
    $readmemh("digitos.txt", pix);
    y = pix[0];

    // esperar 100 ciclos de reloj para que se carguen los datos de prueba
    #100;

    // verificar la salida del modelo
    if (z_valido_out) begin
        $display("Clase: %d, z: %h", clase, z_out);
        reg [4:0] yp = y[0];
        if (clase == yp) begin
            $display("Exactitud: 1");
        end else begin
            $display("Exactitud: 0");
        end
    end

end
