module tambor #(parameter W=16, AW=10)(
    input clk,
    input rst,
    input signed [W-1:0] val_ent,
    input pulsa,
    input [AW-1:0] d,
    output reg signed [15:0] g,
    output val_sal,
    output reg signed [31:0] y
);

reg signed [31:0] memoria [(1 << AW) - 1:0];
reg [16:0] lfsr;
reg [AW-1:0] wp, cuenta;
reg ant;

generate
    for (genvar i = 0; i < 4; i++) begin
        reg [AW-1:0] d_modelo[i];
        reg signed [15:0] g_modelo[i];
        reg [31:0] y_modelo[i];
    end
endgenerate

reg [31:0] error;

initial begin
    for (int i = 0; i < (1 << AW); i++) begin
        memoria[i] <= 0;
    end
    wp <= 0;
    cuenta <= 0;
    lfsr <= 16'dACE1;
    ant <= 0;
end

always @(posedge clk) begin
    if (rst) begin
        // No se borra la memoria con el reset
    end else begin
        // Una muestra cada 3 ciclos como mucho
        if (pulsa && cuenta == 2) begin
            cuenta <= 0;
            g <= memoria[(wp - d + 1) & ((1 << AW) - 1)];
            y <= lfsr[15] ? -(memoria[wp] + ant) * g : (memoria[wp] + ant) * g;
            val_sal <= 1'b1;
            wp <= (wp + 1) & ((1 << AW) - 1);
        end else if (!pulsa && cuenta != 2) begin
            // LFSR de 16 bits avanza en cada muestra
            lfsr <= (lfsr >> 1) ^ (0xB400 if (lfsr & 1) else 0);
            g <= memoria[(wp - d + 1) & ((1 << AW) - 1)];
            y <= lfsr[15] ? -(memoria[wp] + ant) * g : (memoria[wp] + ant) * g;
            wp <= (wp + 1) & ((1 << AW) - 1);
        end else begin
            cuenta <= cuenta + 1;
        end

        // Compara con el modelo cuatro golpes al azar
        for (int i = 0; i < 4; i++) begin
            if (y_modelo[i] != y) begin
                error <= error + 1;
            end
        end
    end
end

always @(posedge clk) begin
    // Banco de soluciones/31-e10-tambor compara con el modelo cuatro golpes al azar
    for (int i = 0; i < 4; i++) begin
        $random(2**AW);
        d_modelo[i] <= {1'b0, d[AW-1:0]};
        g_modelo[i] <= {{15{1'b0}}, 16'd1};
        y_modelo[i] <= 32'd0;
    end
end

endmodule
