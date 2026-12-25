module horner8 #(parameter W=16, parameter F=15, parameter ETAPAS=8) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [W-1:0] x,
    input wire [W-1:0] c0, c1, c2, c3, c4,
    output reg y,
    output reg val_sal
);
    reg [W-1:0] x_reg;
    reg [W-1:0] c0_reg, c1_reg, c2_reg, c3_reg, c4_reg;
    reg [2*W-1:0] prod1, prod2, prod3, prod4;
    reg [2*W-F-1:0] sum1, sum2, sum3;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_reg <= 0;
            c0_reg <= 0;
            c1_reg <= 0;
            c2_reg <= 0;
            c3_reg <= 0;
            c4_reg <= 0;
            y <= 0;
            val_sal <= 0;
        end else if (val_ent) begin
            x_reg <= x;
            c0_reg <= c0;
            c1_reg <= c1;
            c2_reg <= c2;
            c3_reg <= c3;
            c4_reg <= c4;

            // Calcular los productos y sumas con el truncamiento correcto
            prod1 <= {c4_reg, 2*W-1{1'b0}} * x_reg; // Extender a 2W bits
            sum1 <= prod1[2*W-1:W] + c3_reg;       // Truncar a W bits

            prod2 <= sum1 * x_reg;
            sum2 <= prod2[2*W-1:W] + c2_reg;

            prod3 <= sum2 * x_reg;
            sum3 <= prod3[2*W-1:W] + c1_reg;

            prod4 <= sum3 * x_reg;
            y <= prod4[2*W-1:W] + c0_reg;          // Truncar a Q1.15

            val_sal <= 1;
        end else begin
            val_sal <= 0;
        end
    end

endmodule
