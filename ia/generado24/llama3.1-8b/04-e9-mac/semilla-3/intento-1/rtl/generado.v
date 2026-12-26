module mac #(parameter W = 16, G = 8, FO = 15)(input clk, rst, val, ult,
                                             input signed [W-1:0] a, b,
                                             output reg signed [2*W+G-1:0] y,
                                             output reg desb,
                                             output reg signed [W-1:0] val_sal);

reg signed [W-1:0] acum;
reg signed [W-1:0] producto;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        acum <= 0;
        producto <= 0;
    end else if (val == 1'b1) begin
        producto <= a * b + (1 << (2*(W-1)-FO)) - 1 + (((a * b) >> (2*(W-1)-FO)) & 1);
        acum <= acum + producto;
        y <= acum;
    end else if (ult == 1'b1) begin
        desb <= (acum > (1 << (W-1)) || acum < -(1 << (W-1)));
        val_sal <= (acum > (1 << (W-1)) || acum < -(1 << (W-1)));
        y <= ({(acum >> (2*(W-1)-FO)), (acum >> (2*(W-1)-FO-1))} << 1) + ((acum[2*(W-1)-FO+1] & 1'b1) ? 1 : 0);
        acum <= 0;
    end
end

always @(posedge clk) begin
    if (rst == 1'b1) begin
        val <= 0;
    end else if (val == 1'b1) begin
        val <= 0;
    end
end

always @(posedge clk) begin
    if (rst == 1'b1) begin
        ult <= 0;
    end else if (ult == 1'b1) begin
        ult <= 0;
    end
end

endmodule
