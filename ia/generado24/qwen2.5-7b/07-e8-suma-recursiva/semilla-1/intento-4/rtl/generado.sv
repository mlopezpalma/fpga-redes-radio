module suma_recursiva #(parameter W=12, parameter N=8) (
    input logic clk,
    input logic rst,
    input logic ent_val,
    input logic signed [W-1:0] x,
    output logic sal_val,
    output logic signed [W+$clog2(N)-1:0] y
);
    logic signed [W-1:0] x_reg [N-1:0];
    logic signed [W+$clog2(N)-1:0] y_reg;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            for (int i = 0; i < N; i = i + 1) begin
                x_reg[i] <= 0;
            end
            y_reg <= 0;
        end else if (ent_val) begin
            // Shift the registers to the left and update with new value
            for (int i = 0; i < N-1; i = i + 1) begin
                x_reg[i] <= x_reg[i+1];
            end
            x_reg[N-1] <= x;
            y_reg <= y_reg - x_reg[0] + x;
        end
    end

    always_comb begin
        sal_val = (ent_val && ~rst);
    end

endmodule
