module ordenacion (
    input clk,
    input rst,
    input ent_val,
    input signed [47:0] ent,
    output reg sal_val,
    output signed [47:0] sal
);

reg [11:0] comparadores_0 [3];
reg [11:0] comparadores_1 [3];
reg [11:0] comparadores_2 [3];
reg [11:0] comparadores_3 [3];

always @(posedge clk or posedge rst) begin
    if (rst) begin
        for (int i = 0; i < 4; i = i + 1) begin
            for (int j = 0; j < 3; j = j + 1) begin
                comparadores_0[i][j] <= 0;
                comparadores_1[i][j] <= 0;
                comparadores_2[i][j] <= 0;
                comparadores_3[i][j] <= 0;
            end
        end
        sal_val <= 0;
        sal <= 0;
    end else if (ent_val) begin
        // Primera capa de comparadores
        for (int i = 0; i < 3; i = i + 1) begin
            if (comparadores_0[0][i] > comparadores_0[1][i]) begin
                comparadores_1[0][i] <= comparadores_0[0][i];
                comparadores_0[0][i] <= comparadores_0[1][i];
                comparadores_0[1][i] <= comparadores_1[0][i];
            end else begin
                comparadores_1[0][i] <= comparadores_0[0][i];
                comparadores_0[1][i] <= comparadores_0[1][i];
            end
        end

        // Segunda capa de comparadores
        for (int i = 0; i < 2; i = i + 1) begin
            if (comparadores_1[0][i] > comparadores_1[1][i]) begin
                comparadores_2[0][i] <= comparadores_1[0][i];
                comparadores_1[0][i] <= comparadores_1[1][i];
                comparadores_1[1][i] <= comparadores_2[0][i];
            end else begin
                comparadores_2[0][i] <= comparadores_1[0][i];
                comparadores_1[1][i] <= comparadores_1[1][i];
            end
        end

        // Tercera capa de comparadores
        if (comparadores_2[0][0] > comparadores_2[1][0]) begin
            comparadores_3[0][0] <= comparadores_2[0][0];
            comparadores_2[0][0] <= comparadores_2[1][0];
            comparadores_2[1][0] <= comparadores_3[0][0];
        end else begin
            comparadores_3[0][0] <= comparadores_2[0][0];
            comparadores_2[1][0] <= comparadores_2[1][0];
        end

        sal_val <= 1;
        sal <= {comparadores_3[0], comparadores_3[1], comparadores_3[2], comparadores_3[3]};
    end else begin
        sal_val <= 0;
        sal <= 0;
    end
end

endmodule
