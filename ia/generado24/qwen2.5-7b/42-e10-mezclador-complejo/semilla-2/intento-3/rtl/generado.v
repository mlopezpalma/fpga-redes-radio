module mezclador_complejo #(parameter W=12, parameter R=15, parameter LATENCIA=6) (
    input wire clk,
    input wire rst,
    input wire [W-1:0] fcw,
    input wire signed [W-1:0] xi,
    input wire signed [W-1:0] xq,
    output reg signed [W:0] yi,
    output reg signed [W:0] yq
);

reg signed [W+R:0] c, s;
wire signed [W+R:0] ck, sk;

NCO #(.W(W), .R(R)) nco (
    .clk(clk),
    .rst(rst),
    .fcw(fcw),
    .ck(ck),
    .sk(sk)
);

always @(posedge clk or posedge rst) begin
    if (rst) begin
        yi <= 0;
        yq <= 0;
    end else begin
        c <= ck;
        s <= sk;
        yi <= ({1'b0, xi * c + xq * s >> R})[W+R:1];
        yq <= ({1'b0, xq * c - xi * s >> R})[W+R:1];
    end
end

endmodule
