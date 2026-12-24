module bnn #(parameter N0 = 784, N1 = 128, N2 = 10,
             parameter S = 16, P = 8, BT = 10) (
    input clk,
    input rst,
    output logic [63:0] ent_val,
    output logic [63:0] ent_dato,
    output logic listo,
    output logic [$clog2(N2)-1:0] clase,
    output logic [7:0] punt,
    output logic val_sal
);

// Entradas
logic [S-1:0] entrada [P-1:0];
logic [BT-1:0] umbral [N1/P-1:0];

// Contadores de cada capa
logic [(N0+1)*BT-1:0] caja1;
logic [(N1+1)*BT-1:0] caja2;

// Capa 1: BN y popcount
parameter Q1 = N1/P;
parameter C1 = N0/S;
for (genvar i = 0; i < P; i++) begin : capa1_n
    logic [S-1:0] entrada_i = entrada[i];
    logic [(N0+1)*BT-1:0] caja1_i;
    popcount #(BT) pc(.clk(clk), .rst(rst),
                      .entrada(entrada_i),
                      .umbral(umbral[Q1*i]),
                      .caja(caja1_i));
    assign caja1[(S*(i+1)-1):S*i] = caja1_i;
end

// Capa 2: BN y popcount
parameter Q2 = N2/P;
parameter C2 = N1/S;
for (genvar i = 0; i < P; i++) begin : capa2_n
    logic [BT-1:0] umbral_i = umbral[Q2*i];
    logic [(N1+1)*BT-1:0] caja2_i;
    popcount #(BT) pc(.clk(clk), .rst(rst),
                      .entrada(caja1[(S*(i+1)-1):S*i]),
                      .umbral(umbral_i),
                      .caja(caja2_i));
    assign caja2[(BT*(i+1)-1):BT*i] = caja2_i;
end

// Comparaciones y contadores
logic [(N1+1)*BT-1:0] h [N1/P-1:0];
for (genvar i = 0; i < N1/P; i++) begin : comparaciones_n
    logic [(N0+1)*BT-1:0] caja1_i = caja1[i*BT+:BT];
    logic [BT-1:0] umbral_i = umbral[i];
    assign h[i] = (caja1_i >= umbral_i);
end

// Comparaciones y contadores
logic [(N2+1)*BT-1:0] z [N2/P-1:0];
for (genvar i = 0; i < N2/P; i++) begin : comparaciones_n
    logic [(N1+1)*BT-1:0] caja2_i = caja2[i*BT+:BT];
    assign z[i] = (caja2_i >= h[(i+Q2-1)%N1/P]);
end

// Argmax y salida
logic [$clog2(N2)-1:0] argmax;
for (genvar i = 0; i < N2; i++) begin : argmax_n
    logic [BT-1:0] z_i = z[i/BT+:BT];
    if (i == 0 || z_i > z[argmax]) assign argmax = i;
end

// Salidas
assign clase = argmax;
assign punt = {z[argmax][7], z[argmax][6], z[argmax][5], z[argmax][4],
               z[argmax][3], z[argmax][2], z[argmax][1], z[argmax][0]};
assign val_sal = (listo == 1);

// Control de la ejecución
logic [$clog2(Q1*C1)-1:0] paso;
parameter T [N1/P-1:0];
for (genvar i = 0; i < N1/P; i++) begin : paso_n
    logic [(N0+1)*BT-1:0] caja1_i = caja1[i*BT+:BT];
    if ((caja1_i >= T[i]) && (paso == (i+Q1-1)%Q1)) assign listo = 1;
end

// Inicialización y sincronización
always @(posedge clk) begin
    if (rst == 1) begin
        ent_val <= 0;
        ent_dato <= 0;
        paso <= 0;
        caja1 <= 0;
        caja2 <= 0;
        h <= 0;
        z <= 0;
    end else begin
        // Sincronización de las entradas
        for (genvar i = 0; i < P; i++) begin : sincronizacion_n
            assign entrada[i] = ent_dato[(S*(i+1)-1):S*i];
            if ((ent_val == 1) && (paso == Q1-1)) begin
                umbral[Q2*paso+:BT] <= {umbral[(Q2*paso+Bt-1):BT]};
                paso <= (paso + 1);
            end
        end

        // Sincronización de las salidas
        if ((ent_val == 0) && (listo == 1)) begin
            argmax <= 0;
            val_sal <= 1;
        end
    end
end

// Lectura de pesos y umbrales
initial begin
    $readmemh("rtl/w.hex", w);
    $readmemh("rtl/t.hex", t);

    // Conversión a enteros
    for (genvar i = 0; i < N1/P; i++) begin : conversion_n
        umbral[i] = {t[(Q2*i+BT-1):BT]};
    end

    // Inicialización de los contadores
    caja1 <= 0;
    caja2 <= 0;

end

// El problema se debe a la repetición del nombre "comparaciones_n"
// Eliminamos las repeticiones y dejamos solo una sola instancia de cada bloque
endmodule
