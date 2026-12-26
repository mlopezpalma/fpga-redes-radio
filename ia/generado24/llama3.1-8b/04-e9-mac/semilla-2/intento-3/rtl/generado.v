module mac(
    input clk,
    input rst,
    input [W-1:0] a,
    input [W-1:0] b,
    output reg signed [2*W+G-1:0] y,
    output reg desb,
    output reg val,
    output reg ult,
    output reg val_sal
);

reg [15:0] producto;
reg [2*W+G-1:0] acumulador;

always @(posedge clk) begin
    if (rst) begin
        producto <= 16'd0;
        acumulador <= {<<G>{1'b0}};
        val <= 1'b0;
        ult <= 1'b0;
        desb <= 1'b0;
        y <= 2*W+G'd0;
    end else if (val) begin
        producto = a * b + ((a*b[15]) & (1 << FO)) - (1 << FO);
        acumulador = acumulador + producto;
        val <= 1'b0;
        ult <= 1'b0;
    end
end

always @(posedge clk) begin
    if (!rst && !val_sal) begin
        val_sal <= 1'b0;
    end else if (ult) begin
        y <= acumulador >> FO;
        desb <= ((acumulador[2*W+G-1] != 0) && (FO != 15));
        val_sal <= 1'b1;
        val <= 1'b0;
        ult <= 1'b0;
    end else if (!rst && desb) begin
        y <= {<<W{y[W-1]}, W'd0};
        desb <= 1'b0;
    end
end

always @(posedge clk) begin
    if (val || ult) begin
        val <= 1'b0;
        ult <= 1'b0;
    end else if (!rst && !desb && !val_sal) begin
        val <= 1'b1;
    end
end

endmodule
