module mac #(parameter W=16, parameter G=8, parameter FO=15) (
    input wire clk,
    input wire rst,
    input wire val,
    input wire ult,
    input wire signed [W-1:0] a,
    input wire signed [W-1:0] b,
    output reg val_sal,
    output reg signed [W-1:0] y,
    output reg desb
);
    reg signed [2*W+G-1:0] acc;
    reg signed [2*W+G-1:0] prod;
    reg signed [W-1:0] mask = 1 << (2 * W - FO - 1);

    always @(posedge clk) begin
        if (rst) begin
            val_sal <= 0;
            y <= 0;
            desb <= 0;
            acc <= 0;
        end else if (val && !ult) begin
            prod <= a * b;
            acc <= acc + prod;
        end else if (ult) begin
            prod <= a * b;
            acc <= acc + prod;
            if (acc >= mask || acc < -mask) desb <= 1;
            y <= {W{1'b0}} + (acc >> (2 * W - FO));
            val_sal <= 1;
        end else begin
            val_sal <= 0;
        end
    end

endmodule
