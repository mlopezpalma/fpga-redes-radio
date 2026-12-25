module gardner_lineal #(
    parameter W=12, 
    parameter F=16, 
    parameter MU=12, 
    parameter GP=11, 
    parameter GI=18
) (
    input wire clk,
    input wire rst,
    input wire signed [W-1:0] ent,
    output reg signed [W+3:0] sal,
    output reg sal_val,
    output reg signed [31:0] err,
    input wire [F-1:0] paso
);
    // Variables internas
    reg signed [W-1:0] x_m, x_mp1;
    reg signed [2*W+2:0] v1;
    reg signed [W+3:0] sal_int;
    reg [GP-1:0] e_sum;
    reg [GI-1:0] e_sum_shift;

    // Inicialización
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_m <= 0;
            x_mp1 <= 0;
            v1 <= 0;
            sal_int <= 0;
            sal_val <= 0;
            e_sum <= 0;
            e_sum_shift <= 0;
        end else begin
            // Actualización de x_m y x_mp1
            if (paso[F-1] == 1) begin
                x_m <= x_mp1;
                x_mp1 <= ent;
            end

            // Cálculo de v1
            v1 <= {2{ent}} - {2{x_m}};

            // Interpolador lineal
            sal_int <= x_m + (MU * v1 >> GP);

            // Asignación del valor de salida y validación
            sal_val <= 1;
            sal <= sal_int;

            // Cálculo del error
            e_sum <= {e_sum, ent - sal_int} >> 1;
            e_sum_shift <= e_sum[GI-1:0];
            err <= e_sum_shift;
        end
    end
endmodule
