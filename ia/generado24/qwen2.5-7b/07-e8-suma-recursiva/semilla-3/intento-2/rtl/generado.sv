module suma_recursiva #(parameter int W=12, parameter int N=8) (input clk, input rst, input ent_val, input signed [W-1:0] x, output reg signed [W+$clog2(N)-1:0] y, output logic sal_val);
    reg signed [W+$clog2(N)-1:0] y_reg;
    reg signed [W-1:0] buffer [N-1:0];
    integer i;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < N; i = i + 1) begin
                buffer[i] <= 0;
            end
            y_reg <= 0;
            sal_val <= 0;
        end else if (ent_val) begin
            y_reg <= y_reg + buffer[0] - x;
            for (i = N-2; i >= 0; i = i - 1) begin
                buffer[i+1] <= buffer[i];
            end
            buffer[0] <= x;
            sal_val <= 1;
        end else begin
            sal_val <= 0;
        end
    end

endmodule
