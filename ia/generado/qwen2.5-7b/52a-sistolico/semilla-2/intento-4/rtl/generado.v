module sistolico #(parameter N=4, parameter W=8, parameter ACC=24) (
    input wire clk,
    input wire rst,
    input wire [W-1:0] a_col,
    input wire [W-1:0] b_fila,
    output reg ent_val,
    output reg ent_pri,
    output reg ent_ult,
    output reg sal_val,
    output reg [ACC-1:0] c
);

    reg [W-1:0] a_reg, b_reg;
    reg [2*W-1:0] prod_reg, acc_reg;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ent_val <= 0;
            ent_pri <= 0;
            ent_ult <= 0;
            sal_val <= 0;
            a_reg <= 0;
            b_reg <= 0;
            prod_reg <= 0;
            acc_reg <= 0;
        end else begin
            if (ent_val) begin
                a_reg <= a_col;
                b_reg <= b_fila;
                ent_pri <= 1;
                ent_ult <= 0;
            end

            if (ent_pri) begin
                prod_reg <= {a_reg, b_reg};
                acc_reg <= 0;
            end

            // Perform MACs and accumulate results
            for (integer i = 0; i < N; i = i + 1) begin
                for (integer j = 0; j < N; j = j + 1) begin
                    if (i == 0 && j == 0) begin
                        acc_reg <= prod_reg;
                    end else begin
                        acc_reg <= {acc_reg[ACC-2:0], prod_reg[ACC-1]};
                    end
                end
            end

            // Update the output register and set the valid flag
            if (ent_ult && a_col == {(N-1)*W{1'b0}} && b_fila == {(N-1)*W{1'b0})) begin
                c <= acc_reg;
                sal_val <= 1;
            end else begin
                sal_val <= 0;
            end
        end
    end

endmodule
