module complementario_k (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [3:0] k,
    input wire signed [15:0] w,
    input wire signed [15:0] b0,
    input wire signed [31:0] z,
    output reg signed [31:0] theta
);

    localparam FS = 16;
    reg signed [47:0] th;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            th <= 0;
            theta <= 0;
        end else if (val_ent) begin
            reg signed [47:0] thp, e;
            thp = th + ((w - b0) << FS);
            e = (z << FS) - thp;
            th <= thp + (((e + (1 << (k - 1))) >> k));
            theta <= th >> FS;
        end
    end

endmodule
