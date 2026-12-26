module ordenacion (
    input wire clk,
    input wire rst,
    input wire ent_val,
    input wire [47:0] ent,
    output reg sal_val,
    output reg [47:0] sal
);
reg [47:0] temp[3:0];
always @(posedge clk or posedge rst) begin
    if (rst)
        temp[0] <= 4'b0;
end
always @(posedge clk or posedge rst) begin
    else if (temp[0][2:0] > temp[0][3:1])
        temp[1] <= 4*4'd10 + 4'd1;
    else
        temp[1] <= 4*4'd10 + 4'd0;
end
always @(posedge clk or posedge rst) begin
    else if (temp[1][14:12] > temp[1][15:13])
        temp[2] <= 8*4'd10 + 4'd1;
    else
        temp[2] <= 8*4'd10 + 4'd0;
end
always @(posedge clk or posedge rst) begin
    else if (temp[2][26:24] > temp[2][27:25])
        temp[3] <= 12*4'd10 + 4'd1;
    else
        temp[3] <= 12*4'd10 + 4'd0;
end
always @(posedge clk or posedge rst) begin
    if (rst)
        sal_val <= 0;
    else if (clk == 3'd1 && ent_val)
        sal_val <= 0;
    else if (clk == 3'd2 && ent_val)
        sal_val <= 0;
    else if (clk == 3'd3 && ent_val)
        sal_val <= 1;
end
always @(posedge clk or posedge rst) begin
    if (clk == 3'd2 && ent_val)
        sal[47:0] <= temp[0];
end
always @(posedge clk or posedge rst) begin
    if (clk == 3'd2 && ent_val)
        sal[95:48] <= temp[1];
end
always @(posedge clk or posedge rst) begin
    if (clk == 3'd2 && ent_val)
        sal[143:96] <= temp[2];
end
always @(posedge clk or posedge rst) begin
    if (rst)
        sal[191:144] <= 48'b0;
end
endmodule
