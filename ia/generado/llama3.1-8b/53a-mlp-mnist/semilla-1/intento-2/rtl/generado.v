module mlp #(parameter N0 = 784, N1 = 32, N2 = 10, P = 8, WA = 32)(
    input [N0*64-1:0] ent_val,
    input listo,
    output reg [N2-1:0] salida
);

// Capa 1
reg [WA-1:0] w1 [N1/P-1:0];
initial begin
    $readmemh("w1.hex", w1);
end

wire [P-1:0] acumulado_temp [N1/P-1:0];

always @(posedge listo) begin
    for (int i = 0; i < N1/P; i++) begin
        acumulado_temp[i] = {P{1'b0}};
        for (int j = 0; j < P; j++) begin
            acumulado_temp[i][j] <= w1[i][j*8+:8] * ent_val[j+i*P*64];
        end
    end
end

wire [WA-1:0] h;
always @(posedge listo) begin
    for (int i = 0; i < N1/P; i++) begin
        h[i*32+:32] <= {P{1'b0}};
        for (int j = 0; j < P; j++) begin
            h[j+i*P*32] <= $signed(w1[i][j*8+:8]) * ent_val[j+i*P*64];
        end
    end
end

wire [WA-1:0] h_s;
always @(posedge listo) begin
    for (int i = 0; i < N1/P; i++) begin
        h_s[i*32+:32] <= $signed({h[i*32+:32][31], ~h[i*32+:32][31]} << 1);
    end
end

wire [WA-1:0] h_max;
always @(posedge listo) begin
    for (int i = 0; i < N1/P; i++) begin
        h_max[i*32+:32] <= $signed({h_s[i*32+:32][31], ~h_s[i*32+:32][31]} << 1);
    end
end

wire [WA-1:0] h_min;
always @(posedge listo) begin
    for (int i = 0; i < N1/P; i++) begin
        h_min[i*32+:32] <= $signed({h_max[i*32+:32][31], ~h_max[i*32+:32][31]} << 1);
    end
end

wire [WA-1:0] a;
always @(posedge listo) begin
    for (int i = 0; i < N1/P; i++) begin
        a[i*32+:32] <= $signed({h_min[i*32+:32][31], ~h_min[i*32+:32][31]} << 1);
    end
end

wire [WA-1:0] h2;
always @(posedge listo) begin
    for (int i = 0; i < N1/P; i++) begin
        h2[i*32+:32] <= $signed({a[i*32+:32][31], ~a[i*32+:32][31]} << 1);
    end
end

wire [WA-1:0] h2_s;
always @(posedge listo) begin
    for (int i = 0; i < N1/P; i++) begin
        h2_s[i*32+:32] <= $signed({h2[i*32+:32][31], ~h2[i*32+:32][31]} << 1);
    end
end

wire [WA-1:0] h2_max;
always @(posedge listo) begin
    for (int i = 0; i < N1/P; i++) begin
        h2_max[i*32+:32] <= $signed({h2_s[i*32+:32][31], ~h2_s[i*32+:32][31]} << 1);
    end
end

wire [WA-1:0] h2_min;
always @(posedge listo) begin
    for (int i = 0; i < N1/P; i++) begin
        h2_min[i*32+:32] <= $signed({h2_max[i*32+:32][31], ~h2_max[i*32+:32][31]} << 1);
    end
end

// Capa 2
reg [WA-1:0] w2 [N2-1:0];
initial begin
    $readmemh("w2.hex", w2);
end

wire [P-1:0] acumulado_temp2 [N2-1:0];

always @(posedge listo) begin
    for (int i = 0; i < N2; i++) begin
        acumulado_temp2[i] = {P{1'b0}};
        for (int j = 0; j < P; j++) begin
            acumulado_temp2[i][j] <= w2[i][j*8+:8] * h2_min[j+i*P*32];
        end
    end
end

// Salida
reg [N2-1:0] salida_temp;

always @(posedge listo) begin
    for (int i = 0; i < N2; i++) begin
        salida_temp[i] <= $signed(acumulado_temp2[i][31]) > $signed(acumulado_temp2[(i+1)%N2][31]);
    end
end

assign salida = salida_temp;

endmodule
