module complementario_k(
    input clk,
    input rst,
    input signed [15:0] val_ent,
    input [3:0] k,
    output reg signed [15:0] w,
    output reg signed [15:0] b0,
    output wire signed [31:0] z,
    output reg signed [31:0] val_sal,
    output reg signed [31:0] theta
);

reg signed [31:0] th;
reg signed [15:0] thp, e;

always @(posedge clk)
if (rst)
begin
    th <= 0;
    val_sal <= 0;
    theta <= 0;
end

always @(posedge clk)
begin
    thp = th + ((val_ent - b0) << 16);
    e = (z << 16) - thp;
end

always @(posedge clk)
begin
    if (e >= 0)
        th <= thp + (1 << (k[3:0] - 1));
    else
        th <= thp - (1 << (k[3:0] - 1));

    val_sal <= ajusta(th >> 16, 32);
end

always @(posedge clk)
begin
    theta <= ajusta(theta + (th >> 16), 32);
end

function signed [31:0] ajusta(input signed [31:0] v, input integer bits);
    begin
        v &= (1 << bits) - 1;
        if (v >> (bits - 1))
            v -= (1 << bits);
        return v;
    end
endfunction

assign z = b0;

endmodule
