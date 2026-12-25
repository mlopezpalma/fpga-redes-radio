// Módulo de AGC logarítmico con corrección multiplicativa
module agc_log #(parameter W = 12, GW = 16, GF = 8, SL = 15, REF = 512) (
    input logic clk,
    input logic rst,
    input signed [W-1:0] ent,
    output logic signed [W-1:0] sal,
    output logic [GW-1:0] gan
);

// Registros del AGC
reg signed [GF+SL-1:0] acc_reg;
reg signed [W-1:0] p_reg, y_reg;

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        acc_reg <= (1 << GF) << SL;
        p_reg <= 0;
        y_reg <= 0;
    end else begin
        // Paso del AGC
        localparam g = acc_reg >> SL; // g[n]
        logic signed [W-1:0] abs_ent;

        assign abs_ent = ent >= 0 ? ent : -ent;

        // Corrección multiplicativa
        reg signed [GF+SL-1:0] temp_acc;
        temp_acc <= acc_reg + g * ((REF - abs_ent) << GF); // g[n+1]
        acc_reg <= max(1 << SL, min(((1 << (GW+SL-1)) - 1), temp_acc)); // g >= 1

        // Calculo de p y y
        p_reg <= ent * g;
        y_reg <= abs_ent;

        sal <= p_reg >> GF; // Saturado
        gan <= acc_reg[GW-1:0]; // Ganancia sin signo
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
