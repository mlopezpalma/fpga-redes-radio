module mac #(parameter W=16, parameter G=8, parameter FO=15)(input clk, input rst, input val, input ult, input signed [W-1:0] a, input signed [W-1:0] b, output reg val_sal, output reg [W-1:0] y, output reg desb);
    reg [2*W+G-1:0] sum;
    reg [2*W+G-1:0] prod;
    
    always @(posedge clk) begin
        if (rst) begin
            val_sal <= 0;
            y <= 0;
            desb <= 0;
            sum <= 0;
        end else begin
            if (val) begin
                prod <= a * b;
                if (ult) begin
                    sum <= sum + prod;
                    reg [W-1:0] rounded_sum = (sum + (1 << (2*W+G-FO-1)) - 1 + ((sum >> (2*W+G-FO)) & 1)) >> (2*W+G-FO);
                    y <= rounded_sum;
                    desb <= sum[2*W+G];
                    val_sal <= 1;
                end else begin
                    sum <= sum + prod;
                    val_sal <= 0;
                end
            end else if (!ult) begin
                sum <= 0;
                val_sal <= 0;
            end
        end
    end
endmodule
