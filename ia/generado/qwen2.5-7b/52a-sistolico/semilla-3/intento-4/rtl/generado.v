module sistolico #(parameter N=4, parameter W=8, parameter ACC=24) (
    input wire clk,
    input wire rst,
    input wire [W-1:0] a_col,
    input wire [W*(N-1):0] b_fila,
    output reg sal_val
);

reg [ACC-1:0] c [N-1:0][N-1:0];
reg [W-1:0] ent_val, ent_pri, ent_ult;
reg [W*N-1:0] a_reg [N-1:0], b_reg [N-1:0];

always @(posedge clk or posedge rst) begin
    if (rst) begin
        sal_val <= 0;
        for (int i = 0; i < N; i = i + 1) begin
            for (int j = 0; j < N; j = j + 1) begin
                c[i][j] <= 0;
                a_reg[i] <= 0;
                b_reg[j] <= 0;
            end
        end
    end else begin
        if (ent_val) begin
            for (int i = 0; i < N; i = i + 1) begin
                a_reg[i][W*i+:(W)] <= {a_col, a_reg[i][W*i+W-2:W*i]};
                b_reg[i][W*j+:(W)] <= {b_fila[W*(N-1):W*i], b_reg[i][W*i+W-2:W*i]};
            end
        end

        for (int i = 0; i < N; i = i + 1) begin
            for (int j = 0; j < N; j = j + 1) begin
                if (i == j && ent_pri) begin
                    c[i][j] <= b_reg[j];
                end else if (i != j) begin
                    c[i][j] <= c[i][j] + a_reg[i]*b_reg[j];
                end
            end
        end

        sal_val <= 1;
    end
end

endmodule
