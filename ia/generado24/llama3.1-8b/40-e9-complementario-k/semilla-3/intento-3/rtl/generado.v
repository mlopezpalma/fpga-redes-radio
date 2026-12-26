module complementario_k(
    input clk,
    input rst,
    input signed [31:0] val_ent,
    input signed [15:0] w,
    input signed [31:0] z,
    input signed [15:0] b0,
    input [3:0] k,
    output reg signed [31:0] val_sal,
    output reg signed [31:0] theta
);

reg signed [47:0] th;
reg signed [47:0] thp;

always @(posedge clk) begin
    if (rst) begin
        th <= 0;
    end else begin
        thp <= th + ((w - b0) << 16);
        th <= thp + (((((z << 16) - thp) >> k) + (1 << (k-1))) >> k);
    end
end

always @(posedge clk) begin
    if (rst) begin
        val_sal <= 0;
        theta <= 0;
    end else begin
        val_sal <= th[31:0] >> 16;
        theta <= ajusta(thp[31:0], 32); // Redondeo de 48 bits a 32 bits
    end
end

function signed [47:0] ajusta(v, bits);
    v &= (1 << bits) - 1;
    return v - (1 << bits) if (v >> (bits-1)) else v;
endfunction

endmodule
