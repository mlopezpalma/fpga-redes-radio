module aleatorizador8 (
    input clk,
    input rst,
    input carga,
    input [6:0] semilla,
    input autosinc,
    input deshacer,
    output x_val,
    output reg [7:0] x,
    output y_val,
    output reg [7:0] y
);

localparam LATENCIA = 8;

reg [7:0] r;
wire t;
assign t = ((r >> 3) ^ (r >> 6)) & 1;

always @(posedge clk or posedge rst) begin
    if (rst)
        r <= 7'b7F;
    else if (!carga && x_val)
        r <= {t, r[7:1]};
end

assign x = r[7:0];
assign y = x ^ t;

always @(posedge clk or posedge rst) begin
    if (rst || !x_val)
        y_val <= 1'b0;
    else if (!carga && autosinc)
        y_val <= y;
    else if (!carga && deshacer)
        y_val <= x;
end

always @(posedge clk or posedge rst) begin
    if (rst || !x_val)
        x_val <= 1'b0;
    else if (!carga)
        x_val <= 1'b1;
end

endmodule
