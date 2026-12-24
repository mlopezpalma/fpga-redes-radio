module media_exp (
    input  wire clk,
    input  wire rst,
    input  signed [W-1:0] x,
    input  wire x_val,
    output reg signed [W-1:0] y,
    output reg wire y_val
);
parameter W = 16;
parameter K = 4;
parameter G = 4;

reg [W+G-1:0] acc;   // y·2^G
wire v1;

always @(posedge clk)
begin
    if (rst == 1) begin
        acc   <= {W+G{1'b0}};
        v1    <= 1'b0;
        y_val <= 1'b0;
    end else begin
        signed [W+G:0] dif;
        signed [W+G-1:0] red;

        dif = {{(W+G-K){1'b0}}, x} << G - {{(W+G-K){1'b0}}};
        red = acc + {{(W+G-1){1'b0}}, 2**(G-1)};
        if (x_val == 1) begin
            acc <= acc + ((dif >> K) & {{(W+G){1'b0}}});
        end
        v1    <= x_val;
        y_val <= v1;
    end

    y <= red >> G;
end

initial begin
    $readmemh("media_exp.hex", acc);
end

endmodule
