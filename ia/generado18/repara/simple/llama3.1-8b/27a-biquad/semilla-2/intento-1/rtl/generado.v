module biquad #(parameter W = 16, C = 18)(
    input clk,
    input rst,
    input val_ent,
    input [W-1:0] x,
    output reg y,
    output reg desb,
    input [C-2:0] b0, b1, b2,
    input [C-2:0] a1, a2,
    input modo,
    input sat,
    input re
);

reg [W+C+3:0] acc;
reg [C-2:0] e;

always @(posedge clk) begin
    if (rst) begin
        y <= 0;
        desb <= 0;
        acc <= 0;
        e <= 0;
    end else begin
        if (val_ent) begin
            acc <= (acc + x * (2**(C-2))) << C - 1;
            e <= ((acc > (2**C - 1)) ? (2**C - 1) : 0) - acc;
            if (e < 0)
                desb <= 1'b1;
        end else begin
            if (re == 1)
                acc <= (acc + e * (2**(C-2))) << C - 1;
            y <= ((b0 * x + b1 * {x, 1'b0} + b2 * {1'b0, {x[15:0], 1'b0}}) >> W) + ((-a1 * {x[C-1:0], 1'b0}) >> W) + ((-a2 * {x[2*C-2:0], {1'b0, {1'b0, 1'b0}}}) >> W);
        end
    end
end

always @(posedge clk) begin
    if (rst)
        desb <= 1'b0;
    else if (sat == 1 && desb == 1'b1)
        acc <= (acc + 2**(C-2)) << C - 1;
    else if (sat == 0 && desb == 1'b1)
        acc <= (acc - 2**(C-2)) >> C - 1;
end

reg modo_r; // Declaro modo como reg
always @(posedge clk) begin
    if (rst)
        modo_r <= 1'b0;
    else
        modo_r <= modo;
end

assign val_sal = modo_r == 1'b1;

endmodule
