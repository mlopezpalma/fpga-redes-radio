module fm_discriminador (
    input clk,
    input rst,
    input [15:0] x_sal,
    output reg [15:0] audio,
    output reg [15:0] frec,
    output reg [15:0] modulo
);

// Configuración del discriminador FM
parameter W = 16;
parameter F = 8;
parameter ALFA = 5240;

// Instancia de CORDIC vector
cordic_vector #(W, 16, 4) cordic (
    .clk(clk),
    .rst(rst),
    .x_sal(x_sal)
);

// Registros para el discriminador FM
reg [15:0] z;
reg [15:0] z_anterior;
reg [W-1:0] acc;

wire [W-1:0] val_sal;

always @(posedge clk) begin
    // Reset de los registros en cada reloj
    if (rst) begin
        z <= 0;
        z_anterior <= 0;
        acc <= 0;
    end

    // Calcula la salida del CORDIC vector
    val_sal <= cordic.val_sal;

    reg [W-1:0] d;
    reg [15:0] audio_reg;
    reg [15:0] frec_reg;
    reg [15:0] modulo_reg;

    integer i;

    // Calcula el discriminador FM
    for (i = W-1; i >= 0; i--) begin
        if (val_sal[i]) begin
            d <= z - z_anterior;
            acc <= (((d << F) - acc) * ALFA + (1 << 15)) >>> 16;
            audio_reg <= (acc + (1 << (F-1))) >>> F;
            frec_reg <= d;
            modulo_reg <= x_sal;
        end
    end

    // Actualiza los registros para la siguiente iteración
    z_anterior <= z;

    // Asigna las salidas finales
    audio <= audio_reg;
    frec <= frec_reg;
    modulo <= modulo_reg;
end

endmodule
