module biquad_df2t #(parameter W=16, parameter C=18) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [W-1:0] x,
    input wire [C-1:0] b0, b1, b2,
    input wire [C-1:0] a1, a2,
    input wire modo, sat,
    output reg val_sal,
    output reg [W-1:0] y,
    output reg desb
);
    
    // Estados con precisión completa
    reg signed [C-1:0] s1;
    reg signed [C-1:0] s2;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            val_sal <= 0;
            y <= 0;
            desb <= 0;
            s1 <= 0;
            s2 <= 0;
        end else if (val_ent && !desb) begin
            // Cálculo de los productos
            reg signed [C-1:0] prod1, prod2, prod3, prod4;

            prod1 = b1 * x - a1 * y + s2;
            prod2 = b2 * x - a2 * y + s1;

            // Actualización de estados
            s1 <= prod1;
            s2 <= prod2;

            // Cálculo del resultado
            reg signed [W-1:0] result;
            result = b0 * x + s1;

            // Redondeo o truncado
            if (modo == 0) begin
                y <= {result[W-1], result[W-2:0]};
            end else if (modo == 1) begin
                y <= result[W-2:0];
            end

            // Saturación
            if (sat && ((y > W'(2**W-1)) || (y < W'(-(2**W)))) ) begin
                desb <= 1;
                val_sal <= 0;
                y <= W'(y < 0 ? -(2**(W-1)) : 2**(W-1) - 1);
            end else if (!desb && val_ent) begin
                val_sal <= 1;
            end
        end
    end

endmodule
