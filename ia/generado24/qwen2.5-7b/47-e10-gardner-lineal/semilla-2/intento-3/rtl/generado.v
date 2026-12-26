module gardner_lineal #(parameter W=12, parameter F=16, parameter MU=12, parameter GP=11, parameter GI=18) (
    input wire clk,
    input wire rst,
    input wire signed [W-1:0] ent,
    output reg signed [W+3:0] sal,
    output reg sal_val,
    output reg signed [31:0] err,
    input wire [F-1:0] paso
);
    localparam W2 = W + 2;
    reg signed [W2:0] x_m, x_mp1;
    reg signed [W2:0] v1, v2;
    reg signed [W2:0] sal_int;
    reg signed [31:0] e, s_e;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_m <= 0;
            x_mp1 <= 0;
            v1 <= 0;
            v2 <= 0;
            sal_int <= 0;
            err <= 0;
            s_e <= 0;
            sal_val <= 0;
        end else begin
            x_m <= ent;
            x_mp1 <= ent + 1'b1; // Asumiendo que la entrada es una muestra por ciclo, dos por símbolo.
            v1 <= (x_mp1 - x_m) * 2;
            sal_int <= x_m + (v1 * MU / F);
            e <= s_e - (sal_int - ent) * 256; // Ajuste para similitud con la latencia del 47b
            s_e <= {s_e[30:0], e[31]};
            sal_val <= 1;
            if (paso[F-1]) begin
                sal <= sal_int + (v2 * MU / F);
                v2 <= v1 - v2;
            end else begin
                sal <= sal_int;
            end
        end
    end

    assign err = s_e >> GP;

endmodule
