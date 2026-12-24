module media_exp (
    input  wire clk,
    input  wire rst,
    input  signed [15:0] x,
    input  wire x_val,
    output reg signed [15:0] y,
    output reg wire y_val
);

localparam W = 16;
localparam K = 4;
localparam G = 4;

reg [W+G-1:0] acc;   // y·2^G
wire v1;

always @(posedge clk)
begin
    if (rst == 1) begin
        acc   <= {W+G{1'b0}};
        y_val <= 1'b0;
    end else begin
        signed [W+G:0] dif;
        signed [W+G-1:0] red;

        dif = {{(W+G-K){1'b0}}, x} << G - {{(W+G-K){1'b0}}};
        red = acc + {{(W+G-1){1'b0}}, 2**(G-1)};
        if (x_val == 1) begin
            acc <= acc + ((dif >> K) & {{(W+G){1'b0}}});
        end
        y_val <= x_val;
    end

    y <= red[W-1:0];
end

initial begin
    $readmemh("media_exp.hex", acc);
end

endmodule
