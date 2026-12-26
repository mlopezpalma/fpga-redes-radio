module media_exp_k #(parameter W=16, parameter G=8, parameter KB=3) (
    input wire clk,
    input wire rst,
    input wire x_val,
    input wire [W-1:0] x,
    input wire [KB-1:0] k,
    output reg y_val,
    output reg signed [W+G:0] y
);
    reg signed [W+G:0] acc;
    reg [KB-1:0] k_reg;

    always @(posedge clk) begin
        if (rst) begin
            acc <= 0;
            y_val <= 0;
            k_reg <= 0;
        end else begin
            if (x_val) begin
                acc <= acc + ((x << G) - acc) >> k_reg;
            end
            y_val <= 1'b1;
            y <= {y[1:0], (acc + (1 << (G-1))) >> G};
            y_val <= 1'b0;
            k_reg <= k;
        end
    end

endmodule
