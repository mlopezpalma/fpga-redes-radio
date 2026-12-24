module sigma_delta #(
    parameter W = 16,
    parameter ORDER = 2,
    parameter G = 5
) (
    input wire clk,
    input wire rst,
    input wire signed [W-1:0] x,
    output reg y
);
    localparam int W_PLUS_G = W + G;
    reg signed [W_PLUS_G-1:0] w1, w2;
    reg s;

    always @(posedge clk) begin
        if (rst) begin
            w1 <= 0;
            w2 <= 0;
            y <= 1'b0;
        end else begin
            s <= w2[ORDER-1];
            y <= ~s;
            w1 <= w1 + x - v();
            if (ORDER == 2)
                w2 <= w2 + w1 - {2{w1[ORDER]}};
        end
    end

    function signed [W_PLUS_G-1:0] v();
        begin
            reg [W_PLUS_G-1:0] s;
            s = w2; // Assuming we are using the same s here for simplicity.
            return s ? -2**(W-1) : 2**(W-1);
        end
    endfunction
endmodule
