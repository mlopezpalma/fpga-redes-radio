module karplus_strong #(parameter W=16, AW=10)
(
    input clk,
    input rst_n,
    input [AW-1:0] d,
    input g[15:0],
    output reg signed[W-1:0] val_ent,
    output reg pulsa,
    output reg signed[W-1:0] val_sal
);

reg [31:0] modelo[3:0];
reg [AW-1:0] lfsr;
reg [W-1:0] y;

// Inicializa el modelo al reset
initial begin
    for (int i = 0; i < 4; i++) begin
        modelo[i] = $random(31);
    end
end

// Procesa la muestra en cada ciclo de clk
always @(posedge clk) begin
    if (!rst_n) begin
        // No se borra el contenido de memoria al reset
        lfsr <= 0xACE1;
    end else begin
        // Avanza el LFSR y decide el signo de la media
        lfsr <= (lfsr >> 1) ^ ((1 << 15) ? 0xB400 : 0);
        
        // Calcula la muestra según el modelo proporcionado
        val_ent <= signed[W-1:0]($signed(modelo[$random(4)]));
        pulsa <= $random();
    end
    
    // Actualiza la salida del tambor cada 3 ciclos de clk
    if (cnt == 3) begin
        y <= karplus_strong_muestra(d, g, lfsr);
        cnt <= 0;
    end else begin
        cnt <= cnt + 1;
    end
end

// Módulo que calcula la muestra según el modelo proporcionado
function signed[W-1:0] karplus_strong_muestra(input [AW-1:0] d, input [15:0] g, input [AW-1:0] lfsr);
    localparam M = (1 << AW) - 1;
    
    // Lee la memoria y calcula el ruido
    integer q, m, y;
    reg [16:0] p;
    reg exc;
    begin
        q = mem[(wp - d + 1) & M];
        exc = pulsa || cuenta != 0;
        cuenta <= (d - 1) if (pulsa) else ((cuenta - 1) if (cuenta) else 0);
        
        // Avanza el LFSR y decide el signo de la media
        ruido <= (lfsr - (1 << 16)) if (lfsr >> 15) else lfsr;
        neg <= lfsr & 1;
        lfsr <= (lfsr >> 1) ^ ((1 << 15) ? 0xB400 : 0);
        
        // Calcula la muestra según el modelo proporcionado
        p = (q + ant) * g;
        m = (p + (1 << 16)) >> 17;
        y <= ruido if (exc) else ((-m if (neg) else m));
        y <= ((y + (1 << (W - 1))) & ((1 << W) - 1)) - (1 << (W - 1)); // W bits, como el HDL
    end
    
    // Actualiza la memoria y devuelve la muestra
    mem[wp] <= y;
    wp <= (wp + 1) & M;
    
    return y;
end

// Registra las variables del módulo
reg [AW-1:0] mem[(1 << AW)-1:0];
reg [31:0] modelo[3:0];
reg [W-1:0] y;
reg pulsa, neg;
reg [16:0] ruido;
reg [15:0] p;
integer q, m, exc;
reg [AW-1:0] lfsr, d_reg, g_reg;
reg [31:0] ant, wp;
reg [2:0] cnt;

initial begin
    // Inicializa el modelo al reset
    for (int i = 0; i < 4; i++) begin
        modelo[i] = $random(31);
    end
    
    // Inicializa la memoria y las variables del módulo
    mem <= '{default:0};
    wp <= 0;
    ant <= 0;
end

// Registra los puertos de entrada
assign d_reg = d;
assign g_reg[15:0] = g;

// Sincronizador para reducir la frecuencia de clk
always @(posedge clk) begin
    if (!rst_n) begin
        cnt <= 0;
    end else begin
        // Produce una muestra cada 3 ciclos de clk
        if (cnt == 3) begin
            y <= karplus_strong_muestra(d_reg, g_reg, lfsr);
            cnt <= 0;
        end else begin
            cnt <= cnt + 1;
        end
    end
    
    // Sincroniza los puertos de entrada
    if (cnt == 3) begin
        d_reg <= d;
        g_reg <= g;
    end
end

// Registra la salida del módulo
assign val_sal = y;

endmodule
