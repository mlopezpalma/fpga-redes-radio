module bnn (
    input clk,
    input rst,
    output reg [31:0] ent_val,
    output reg [31:0] ent_dato,
    output reg [31:0] listo,
    output reg [31:0] val_sal,
    output reg [7:0] clase,
    output reg [7:0] punt,
    input [15:0] w [(N1/P)*(N2/P)],
    input [15:0] t [(N1/P)]
);

parameter N0 = 784;
parameter N1 = 128;
parameter N2 = 10;
parameter S = 16;
parameter P = 8;
parameter BT = 10;

reg [N0-1:0] red_binaria [(N1/P)];
reg [7:0] contador [(N1/P)];
reg [BT-1:0] cuenta [(N1/P)];

// Módulo popcount
wire [S-1:0] popcount [(N1/P)];

assign popcount[i] = (contador[i][BT-1] == 10'b0000000000) ? contador[i][BT-2] : contador[i][BT-1];

for (genvar i=0; i<(N1/P); i++) begin
    assign red_binaria[i] = |{w[P*i+S-1:P*i], t[i]};
end

reg [(BT-1):0] suma [(N1/P)];
for (genvar j=0; j<N2; j++) begin
    for (genvar i=0; i<(N1/P); i++) begin
        assign suma[i] = red_binaria[P*i][7] ? cuenta[i] : 10'b0000000000;
    end

    reg [(BT-1):0] maximo [(N2)];
    for (genvar i=0; i<N2; i++) begin
        assign maximo[i] = suma[P*i][BT-1] == 10'b0000000000 ? suma[P*i][BT-2] : suma[P*i][BT-1];
    end

    always @(posedge clk) begin
        if (rst == 1'b1) begin
            clase <= 8'd0;
            punt <= 8'd0;
        end else begin
            for (genvar i=0; i<N2; i++) begin
                if (maximo[i] > maximo[clase]) begin
                    clase <= i;
                    punt <= maximo[i];
                end
            end

            val_sal <= 1'b0;
            listo <= 1'b0;
            if (cnt == N2) begin
                val_sal <= 1'b1;
                listo <= 1'b1;
            end
        end
    end

    for (genvar i=0; i<(N1/P); i++) begin
        if (red_binaria[P*i][7]) begin
            cuenta[i] <= popcount[i];
        end else begin
            cuenta[i] <= 10'b0000000000;
        end
    end

end

reg [(BT-1):0] maximo_oculto [(N1/P)];
for (genvar i=0; i<(N1/P); i++) begin
    assign maximo_oculto[i] = red_binaria[P*i][7] ? cuenta[i] : 10'b0000000000;
end

reg [(BT-1):0] maximo_salida [(N2)];
for (genvar i=0; i<N2; i++) begin
    assign maximo_salida[i] = suma[P*i][BT-1] == 10'b0000000000 ? suma[P*i][BT-2] : suma[P*i][BT-1];
end

reg [(7):0] clase_salida;
reg [(7):0] punt_salida;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        clase_salida <= 8'd0;
        punt_salida <= 8'd0;
    end else begin
        for (genvar i=0; i<N2; i++) begin
            if (maximo[i] > maximo[clase_salida]) begin
                clase_salida <= i;
                punt_salida <= maximo[i];
            end
        end

        val_sal <= 1'b0;
        listo <= 1'b0;
        if (cnt == N2) begin
            val_sal <= 1'b1;
            listo <= 1'b1;
        end
    end
end

reg [(BT-1):0] suma_contadores [(N1/P)];
for (genvar i=0; i<(N1/P); i++) begin
    if (red_binaria[P*i][7]) begin
        assign suma_contadores[i] = popcount[i];
    end else begin
        assign suma_contadores[i] = 10'b0000000000;
    end
end

reg [(BT-1):0] cuenta_oculto [(N1/P)];
for (genvar i=0; i<(N1/P); i++) begin
    if (red_binaria[P*i][7]) begin
        assign cuenta_oculto[i] = suma_contadores[i];
    end else begin
        assign cuenta_oculto[i] = 10'b0000000000;
    end
end

reg [(BT-1):0] maximo_oculto [(N1/P)];
for (genvar i=0; i<(N1/P); i++) begin
    assign maximo_oculto[i] = red_binaria[P*i][7] ? cuenta_oculto[i] : 10'b0000000000;
end

reg [(BT-1):0] maximo_salida [(N2)];
for (genvar i=0; i<N2; i++) begin
    assign maximo_salida[i] = suma[P*i][BT-1] == 10'b0000000000 ? suma[P*i][BT-2] : suma[P*i][BT-1];
end

reg [(7):0] clase;
reg [(7):0] punt;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        clase <= 8'd0;
        punt <= 8'd0;
    end else begin
        for (genvar i=0; i<N2; i++) begin
            if (maximo[i] > maximo[clase]) begin
                clase <= i;
                punt <= maximo[i];
            end
        end

        val_sal <= 1'b0;
        listo <= 1'b0;
        if (cnt == N2) begin
            val_sal <= 1'b1;
            listo <= 1'b1;
        end
    end
end

reg [(7):0] clase_salida;
reg [(7):0] punt_salida;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        cnt <= N2;
    end else begin
        if (cnt == N2) begin
            cnt <= N2;
        end else begin
            for (genvar i=0; i<(N1/P); i++) begin
                if (red_binaria[P*i][7]) begin
                    contador[i] <= popcount[i];
                end else begin
                    contador[i] <= 10'b0000000000;
                end

                cuenta[i] <= suma_contadores[i];
            end
        end
    end
end

// Módulo de inicialización
initial begin
    rst <= 1'b1;
    cnt <= N2;

    for (genvar i=0; i<(N1/P); i++) begin
        contador[i] <= 10'b0000000000;
        cuenta[i] <= 10'b0000000000;
    end

    val_sal <= 1'b0;
    listo <= 1'b0;

end

endmodule
