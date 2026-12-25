module tmds (
    input clk,
    input rst,
    input [7:0] d,
    output reg [9:0] q
);

reg [3:0] cnt;
reg [1:0] c;

always @(posedge clk)
begin
    if (rst)
        begin
            cnt <= 0;
            c <= 2'b00;
        end
    else
        case (c)
            2'b00:
                begin
                    cnt[3] <= cnt[3] + d[7];
                    cnt[2:0] <= {cnt[2], cnt[1], cnt[0]} + d[6:0];
                end
            default:
                cnt <= {cnt[2], cnt[1], cnt[0]};
        endcase
end

assign q = {cnt[3], cnt[2], cnt[1], cnt[0]};
endmodule

module tb (
    input clk,
    input rst,
    output [9:0] de
);

reg clk, rst;

initial begin
    clk = 0;
    rst = 0;
    forever #5 clk = ~clk;
end

tmds tmds_cnt4_sign_div_32_e11 (
    .clk(clk),
    .rst(rst),
    .d(8'd123),
    .q(de)
);

initial begin
    rst = 1;
    #10
    rst = 0;
end

endmodule
