// Módulo generador_lvds: genera el formato LVDS-IQ según las entradas de clk, rst, modo2r y i0, q0, i1, q1.
module generador_lvds(
    input  wire clk,
    input  wire rst,
    input  wire [1:0] modo2r,
    input  wire signed [11:0] i0,
    input  wire signed [11:0] q0,
    input  wire signed [11:0] i1,
    input  wire signed [11:0] q1,

    output reg toma,
    output reg [5:0] d_r,
    output reg [5:0] d_f,
    output reg fr_r,
    output reg fr_f
);

// Registro de estado para sincronizar el cambio de muestra en modo 2R2T.
reg [1:0] muestras;

// Módulo modelo_49a: reutilización del módulo de 49a-lvds-iq.
module modelo_49a(
    input  wire clk,
    input  wire rst,

    output reg toma,
    output reg [5:0] d_r,
    output reg [5:0] d_f,
    output reg fr_r,
    output reg fr_f
);

// Instancia del módulo modelo_49a.
modelo_49a inst_modelo(
    .clk(clk),
    .rst(rst),

    .toma(toma_modelo),
    .d_r(d_r_modelo),
    .d_f(d_f_modelo),
    .fr_r(fr_r_modelo),
    .fr_f(fr_f_modelo)
);

// Sincronización del cambio de muestra en modo 2R2T.
always @(posedge clk) begin
    if (rst) muestras <= 0;
    else if (modo2r == 1) muestras <= muestras + 1;
end

// Generación del formato LVDS-IQ según el modo y las entradas de muestra.
always @(posedge clk) begin
    case (modo2r)
        0: begin // Modo 1R1T: IMSB, QMSB, ILSB, QLSB
            toma <= !toma;
            d_r[5] <= i0[11];
            d_r[4] <= q0[11];
            d_r[3] <= i0[10];
            d_r[2] <= q0[10];
            d_r[1] <= i0[9];
            d_r[0] <= q0[9];

            d_f[5] <= i1[11];
            d_f[4] <= q1[11];
            d_f[3] <= i1[10];
            d_f[2] <= q1[10];
            d_f[1] <= i1[9];
            d_f[0] <= q1[9];

            fr_r <= i0[11];
            fr_f <= i1[11];
        end
        1: begin // Modo 2R2T: I1M, Q1M, I1L, Q1L, I2M, Q2M, I2L, Q2L
            toma <= !toma;
            d_r[5] <= i0[11];
            d_r[4] <= q0[11];
            d_r[3] <= i1[10];
            d_r[2] <= q1[10];
            d_r[1] <= i0[9];
            d_r[0] <= q0[9];

            d_f[5] <= i1[11];
            d_f[4] <= q1[11];
            d_f[3] <= i2[10];
            d_f[2] <= q2[10];
            d_f[1] <= i1[9];
            d_f[0] <= q1[9];

            fr_r <= i0[11];
            fr_f <= i1[11];
        end
    endcase
end

// Sincronización del formato LVDS-IQ con el modelo de 49a.
always @(posedge clk) begin
    if (rst) begin
        toma_modelo <= 0;
        d_r_modelo <= 6'd0;
        d_f_modelo <= 6'd0;
        fr_r_modelo <= 1'b0;
        fr_f_modelo <= 1'b0;
    end else if (toma) begin
        toma_modelo <= 1'b1;
        d_r_modelo <= d_r;
        d_f_modelo <= d_f;
        fr_r_modelo <= fr_r;
        fr_f_modelo <= fr_f;

        // Simulación del modelo de 49a.
        assign toma = toma_modelo;
        assign d_r = d_r_modelo;
        assign d_f = d_f_modelo;
        assign fr_r = fr_r_modelo;
        assign fr_f = fr_f_modelo;
    end
end

// Salidas del módulo generador_lvds.
assign toma = inst_modelo.toma;
assign d_r = inst_modelo.d_r;
assign d_f = inst_modelo.d_f;
assign fr_r = inst_modelo.fr_r;
assign fr_f = inst_modelo.fr_f;

endmodule
