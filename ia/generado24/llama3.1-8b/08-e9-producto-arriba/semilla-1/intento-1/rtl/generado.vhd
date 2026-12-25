-- VHDL-2008: producto_arriba
module producto_arriba(
    clk,
    rst,
    a,
    b,
    y
);

input  clk;
input  rst;
input  [15'd0+:signed] a;
input  [15'd0+:signed] b;
output [15'd0+:signed] e;

reg signed [15:0] y_reg;
wire [15:0] e;

always @(posedge clk) begin
    if (rst) begin
        e = 'd0;
    end else begin
        // Redondeo hacia arío
        y_reg = saturar(a * b + 1 << F, W);
        e = y_reg;
    end
end

endmodule

// Saturar
module saturar(
    q,
    w,
    e
);

input  [15:0] q;
input  [7:0] w;
output [15:0] e;

reg signed [15:0] e;

always @(q, w) begin
    if (w == F) begin
        e = 'd0;
    end else if (w > F) begin
        e = {1'b1, 16'd0} - 2 ** (W-1);
    end else begin
        e = q;
    end
end

endmodule
