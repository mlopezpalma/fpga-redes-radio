module sigma_delta #(parameter W=16, parameter ORDEN=2, parameter G=5) (
    input wire clk,
    input wire rst,
    input wire signed [W-1:0] x,
    output reg y
);
    localparam bi = W + G;
    reg signed [bi-1:0] w1, w2;
    reg s;
    reg v;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            w1 <= 0;
            w2 <= 0;
        end else begin
            s = w2 ? -1 : 1;
            y <= ~s;
            v <= s << (W-1);
            case (ORDEN)
                1: begin
                    w1 <= w1 + x - v;
                end
                2: begin
                    w1 <= w1 + x - v;
                    if (w1[bi-1]) begin
                        w1 = {~w1, 0};
                    end
                    if (w2[bi-1]) begin
                        w2 = {~w2, 0};
                    end
                    w2 <= w2 + w1 - 2*v;
                end
            endcase
        end
    end

endmodule
