module suavizado #(parameter W=16, parameter K=4) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [W-1:0] x,
    output reg y,
    output reg val_sal
);

reg [W+K-1:0] state;

always @(posedge clk or posedge rst) begin
    if (rst)
        state <= 0;
    else if (val_ent) begin
        state <= state + x - (state >> K);
    end
end

assign y = (state + (1 << (K-1))) >> K;

always @(posedge clk or posedge rst) begin
    if (rst)
        val_sal <= 0;
    else if (val_ent)
        val_sal <= 1;
end

endmodule
