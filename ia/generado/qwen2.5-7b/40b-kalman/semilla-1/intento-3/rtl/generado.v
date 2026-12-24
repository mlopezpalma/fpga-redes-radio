module kalman (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [15:0] w,
    input wire [31:0] z,
    output reg [47:0] theta,
    output reg [31:0] sesgo,
    output reg anom,
    output reg k0
);

parameter FP = 16;
parameter KB = 24;
parameter SK = 4;
parameter WY = 25;
parameter GAMMA = 16;
parameter NREJ = 10;
parameter Q00 = 43;
parameter Q11 = 1024;
parameter R = 9_000_000;
parameter P0 = 1 << 28;
parameter PB0 = 1 << 22;

reg [47:0] p00, p01, p11;
reg [23:0] k0m, k1m;
reg nrech;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        theta <= 0;
        sesgo <= 0;
        anom <= 0;
        k0 <= 0;
        p00 <= P0;
        p01 <= 0;
        p11 <= PB0;
        nrech <= 0;
    end else if (val_ent) begin
        reg [47:0] y, s, p00m, p01m, p11m, k0y, k1y;

        // Predicción
        theta <= theta + w - sesgo;
        p00m <= p00 - 2*p01 + p11 + Q00;
        p01m <= p01 - p11;
        p11m <= p11 + Q11;

        // Innovación
        y <= z - theta;
        s <= p00m + R;

        // Anomalía
        reg [24:0] yi, lim = 1 << (WY-1);
        yi <= {y[31:FP], y[FP-1:0]};
        anom <= (yi >= lim || yi < -lim) || ((yi * yi) >> FP > GAMMA * s);

        // Corrección
        if (!anom && !nrech[NREJ-1:0]) begin
            k0y = p00m / s;
            k1y = p01m / s;

            // Redondeo y desplazamiento aritmético
            theta <= theta + red(k0y * y, KB);
            sesgo <= sesgo + red(k1y * y, SK);

            // Actualización de las covarianzas
            p00 <= p00 - red(k0y * p00m, KB);
            p01 <= p01 - red(k0y * p01m, KB);
            p11 <= p11 - red(k1y * p01m, SK);

        end else begin
            nrech <= 0;
        end

        // Salida
        k0 <= k0y;
    end else begin
        theta <= theta;
        sesgo <= sesgo;
        anom <= 0;
        k0 <= 0;
    end
end

function red;
    input reg [47:0] v;
    input integer s;
    output reg [47:0] result;

    assign result = (v + (1 << (s - 1))) >> s;
endfunction

endmodule
