module complementario_k (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input [3:0] k,
    input signed [15:0] w,
    input signed [15:0] b0,
    input signed [31:0] z,
    output reg signed [31:0] theta
);

    localparam FS = 16;

    reg signed [47:0] th;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            th <= 0;
            theta <= 0;
        end else if (val_ent) begin
            reg signed [31:0] thp, e;
            thp = {th[47:FS], th[FS-1:0]} + {(w - b0) << FS};
            e = {{z[31:0]}, 0} - thp;
            theta <= (thp + ((e + 2**(k-1)) >> k))[31:0];
            th <= {theta, 0};
        end
    end

endmodule
