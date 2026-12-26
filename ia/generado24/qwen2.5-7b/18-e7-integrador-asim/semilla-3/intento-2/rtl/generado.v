module integrador_asim #(parameter W=16, parameter A=20) (
    input wire clk,
    input wire rst,
    input wire x_val,
    input wire resta,
    input wire [W-1:0] x,
    output reg [A-1:0] y,
    output reg sat
);
    reg [W-1:0] sum;
    always @(posedge clk) begin
        if (rst) begin
            y <= 0;
            sat <= 0;
        end else if (x_val) begin
            sum <= resta ? y - x : y + x;
            y <= sum[A-1:A-W+1];
            sat <= (sum > A'(2**(A-1)-1)) || (sum < A'(-(2**(A-1))));
        end
    end
endmodule
