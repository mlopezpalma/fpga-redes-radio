module horner8 #(parameter W=16, parameter F=15) (
    input wire clk,
    input wire rst,
    input logic val_ent,
    input logic signed [W-1:0] x,
    input logic signed [W-1:0] c0,
    input logic signed [W-1:0] c1,
    input logic signed [W-1:0] c2,
    input logic signed [W-1:0] c3,
    input logic signed [W-1:0] c4,
    output logic val_sal,
    output logic signed [W+F-1:0] y
);
    // Registro para x
    logic signed [W-1:0] x_reg;

    // Registros intermedios para los productos y sumas
    logic signed [2*W-F-1:0] prod1, prod2, prod3, prod4;
    logic signed [W+F-1:0] sum1, sum2, sum3;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            x_reg <= 0;
            val_sal <= 0;
            y <= 0;
        end else if (val_ent) begin
            // Registro el valor de entrada en la primera etapa
            x_reg <= x;

            // Cálculo del primer producto y suma
            prod1 <= x_reg * c4 >> F;
            sum1 <= prod1 + c3;

            // Segunda etapa: segundo producto y suma
            prod2 <= x_reg * sum1 >> F;
            sum2 <= prod2 + c2;

            // Tercera etapa: tercer producto y suma
            prod3 <= x_reg * sum2 >> F;
            sum3 <= prod3 + c1;

            // Cuarta etapa: cuarto producto y suma final
            prod4 <= x_reg * sum3 >> F;
            y <= prod4 + c0;

            val_sal <= 1; // Establece la señal de salida al final del proceso
        end else begin
            val_sal <= 0;
        end
    end

endmodule
