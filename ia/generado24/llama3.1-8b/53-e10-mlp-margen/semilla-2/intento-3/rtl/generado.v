module mlp_margen #(parameter N0 = 784, N1 = 32, N2 = 10, P = 8, WA = 32)(
    input clk,
    input rst,
    input ent_val,
    input [63:0] ent_dato,
    output listo,
    output reg val_sal,
    output reg [3:0] clase,
    output reg [WA-1:0] punt
);
    // Módulo de la capa oculta
    module capa_oculta #(parameter N = 784, K = 32)(
        input clk,
        input rst,
        input ent_val,
        input [63:0] ent_dato,
        output reg [K-1:0] salida
    );
        // pesos y bias de la capa oculta
        parameter WOC = 16'd256;
        parameter BOc = 32'd256;
        reg [WOC*N-1:0] woc;
        reg [BOc-1:0] boc;
        
        always @(posedge clk) begin
            if (rst) begin
                woc <= '0;
                boc <= '0;
            end else if (ent_val) begin
                // inicializar pesos y bias aleatoriamente
                for (int i = 0; i < WOC*N; i++) begin
                    woc[i] = $random();
                end
                for (int i = 0; i < BOc; i++) begin
                    boc[i] = $random();
                end
            end
        end
        
        always @(posedge clk) begin
            if (ent_val && !rst) begin
                // calcular salida de la capa oculta
                for (int i = 0; i < K; i++) begin
                    reg tmp;
                    tmp = boc[i];
                    for (int j = 0; j < WOC*N; j += WOC) begin
                        tmp += woc[j+i] * ent_dato[j+j+N-1];
                    end
                    salida[i] <= #1 tmp;
                end
            end
        end
    endmodule
    
    // Módulo de la capa de salida
    module capa_salida #(parameter N = 32, K = 10)(
        input clk,
        input rst,
        input ent_val,
        input [N-1:0] entrada,
        output reg [K-1:0] salida
    );
        // pesos y bias de la capa de salida
        parameter WOS = 16'd256;
        parameter BOS = 32'd256;
        reg [WOS*K-1:0] wos;
        reg [BOS-1:0] bos;
        
        always @(posedge clk) begin
            if (rst) begin
                wos <= '0;
                bos <= '0;
            end else if (ent_val) begin
                // inicializar pesos y bias aleatoriamente
                for (int i = 0; i < WOS*K; i++) begin
                    wos[i] = $random();
                end
                for (int i = 0; i < BOS; i++) begin
                    bos[i] = $random();
                end
            end
        end
        
        always @(posedge clk) begin
            if (ent_val && !rst) begin
                // calcular salida de la capa de salida
                for (int i = 0; i < K; i++) begin
                    reg tmp;
                    tmp = bos[i];
                    for (int j = 0; j < WOS*K; j += WOS) begin
                        tmp += wos[j+i] * entrada[j+j+N-1];
                    end
                    salida[i] <= #1 tmp;
                end
            end
        end
    endmodule
    
    // Módulo principal
    reg [N0-1:0] x;
    reg [N1-1:0] h;
    reg [N2-1:0] z, orden;
    
    always @(posedge clk) begin
        if (rst) begin
            val_sal <= 0;
            clase <= 4'b0000;
            punt <= 32'd0;
        end else if (ent_val) begin
            // calcular salida de la red neuronal
            x <= ent_dato[N1+:N0];
            capa_oculta #(N0, N1) oculta(clk, rst, ent_val, x, h);
            capa_salida #(N1, N2) salida(clk, rst, ent_val, h, z);
            
            // calcular la segunda clase y el margen
            reg [N2-1:0] c1, c2;
            orden <= z;
            c1 <= orden[0];
            c2 <= orden[1];
            val_sal <= 1;
            clase <= c1;
            punt <= {z[c1][31], z[c1][30], z[c1][29], z[c1][28], z[c1][27],
                     z[c1][26], z[c1][25], z[c1][24], z[c1][23], z[c1][22],
                     z[c2][21], z[c2][20], z[c2][19], z[c2][18], z[c2][17],
                     z[c2][16], z[c2][15], z[c2][14], z[c2][13], z[c2][12]};
        end
    end
    
    always @(posedge clk) begin
        if (rst) begin
            listo <= 0;
        end else if (ent_val && !rst) begin
            listo <= 1;
        end
    end
endmodule
