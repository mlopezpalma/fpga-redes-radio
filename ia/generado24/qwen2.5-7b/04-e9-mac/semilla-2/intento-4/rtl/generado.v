module mac #(parameter W=16, parameter G=8, parameter FO=15) (
    input clk,
    input rst,
    input val,
    input ult,
    input signed [W-1:0] a,
    input signed [W-1:0] b,
    output reg val_sal,
    output reg signed [W-1:0] y,
    output reg desb
);
    reg signed [2*W+G-1:0] accu;
    reg [W-1:0] overflow_val;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            val_sal <= 0;
            y <= 0;
            desb <= 0;
            accu <= 0;
        end else if (val && !ult) begin
            accu <= accu + a * b;
        end else if (ult) begin
            // Redondeo del acumulador
            overflow_val = {accu[2*W+G-1], accu[2*W+G-FO:0]};
            y <= overflow_val[W-1:0];
            desb <= 1'b1;
            // Saturación
            if (y == -1 << W) begin
                desb <= 1'b0;
            end
            accu <= {overflow_val[W-1], y};
            val_sal <= 1;
        end else if (!val) begin
            val_sal <= 0;
            desb <= 0;
            accu <= 0;
        end
    end

endmodule
