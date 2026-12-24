module kalman #(parameter FP=16, KB=24, SK=4, WY=25, GAMMA=16, NREJ=10, Q00=43, Q11=1024, R=9_000_000, P0=1<<28, PB0=1<<22) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [15:0] w,
    input wire [31:0] z,
    output reg theta,
    output reg sesgo,
    output reg anom,
    output reg k0
);

reg [47:0] p00, p01, p11;
reg [23:0] k0m, k1m;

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
            k0m <= p00m / s;
            k1m <= p01m / s;
            theta <= theta + (k0m * y);
            sesgo <= sesgo + (k1m * y);
            p00 <= p00 - (k0m * p00m);
            p01 <= p01 - (k0m * p01m);
            p11 <= p11 - (k1m * p01m);
        end else begin
            nrech <= 0;
        end

        // Salida
        k0 <= k0m;
    end else begin
        theta <= theta;
        sesgo <= sesgo;
        anom <= 0;
        k0 <= 0;
    end
end

endmodule
