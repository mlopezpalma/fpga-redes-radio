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
        localparam g = acc >> SL; // g[n]
        logic signed [W-1:0] abs_ent;

        assign abs_ent = ent >= 0 ? ent : -ent;

        // Corrección multiplicativa
        acc <= acc + g * ((REF - abs_ent) << GF); // g[n+1]

        // Limites de la ganancia
        acc <= max(1 << SL, min(((1 << (GW+SL-1)) - 1), acc)); // g >= 1

        sal <= p >> GF; // Saturado
        gan <= acc[GW-1:0]; // Ganancia sin signo
    end
end

// Función de máximo
function logic signed [W-1:0] max (logic signed [W-1:0] a, logic signed [W-1:0] b);
  begin
    if (a > b) return a;
    else return b;
  end
endfunction

// Función de mínimo
function logic signed [W-1:0] min (logic signed [W-1:0] a, logic signed [W-1:0] b);
  begin
    if (a < b) return a;
    else return b;
  end
endfunction

endmodule
