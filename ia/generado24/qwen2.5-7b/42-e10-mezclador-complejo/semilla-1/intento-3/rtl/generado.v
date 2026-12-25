module mezclador_complejo #(
    parameter W = 12,
    localparam R = 15,
    localparam LATENCIA = 6
) (
    input wire clk,
    input wire rst,
    input wire [31:0] fcw,
    input wire signed [W-1:0] xi,
    input wire signed [W-1:0] xq,
    output reg signed [W+1:0] yi,
    output reg signed [W+1:0] yq
);

reg signed [W+2:0] c;
reg signed [W+2:0] s;
wire signed [W+2:0] ck, sk;

nco #(
    .R(R),
    .LATENCIA(LATENCIA)
) nco_inst (
    .clk(clk),
    .rst(rst),
    .fcw(fcw),
    .ck(ck),
    .sk(sk)
);

always @(posedge clk or posedge rst) begin
    if (rst) begin
        c <= 0;
        s <= 0;
    end else begin
        c <= ck;
        s <= sk;
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        yi <= 0;
        yq <= 0;
    end else begin
        yi <= $signed({xi, 1'b0} * c + {xq, 1'b0} * s >> R);
        yq <= $signed({xq, 1'b0} * c - {xi, 1'b0} * s >> R);
    end
end

endmodule
