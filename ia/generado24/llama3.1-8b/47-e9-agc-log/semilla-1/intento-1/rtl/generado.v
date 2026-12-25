// Módulo de AGC logarítmico con corrección multiplicativa
module agc_log #(parameter W = 12, GW = 16, GF = 8, SL = 15, REF = 512) (
    input logic clk,
    input logic rst,
    input signed [W-1:0] ent,
    output logic signed [W-1:0] sal,
    output logic [GW-1:0] gan
);

// Registros del AGC
reg signed [GF+SL-1:0] acc;
reg signed [W-1:0] p, y;

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        acc <= (1 << GF) << SL;
        p <= 0;
        y <= 0;
    end else begin
        // Paso del AGC
        g = acc >> SL; // g[n]
        p = ent * g; // p[n+1]
        y = max(-((1 << (W-1)) - 1), min(((1 << (W-1)) - 1), y)); // |y[n]|

        // Corrección multiplicativa
        acc <= acc + g * ((REF - abs(y)) << GF); // g[n+1]

        // Limites de la ganancia
        acc <= max(1 << SL, min(((1 << (GW+SL-1)) - 1), acc)); // g >= 1

        sal <= p >> GF; // Saturado
        gan <= acc[GW-1:0]; // Ganancia sin signo
    end
end

endmodule
