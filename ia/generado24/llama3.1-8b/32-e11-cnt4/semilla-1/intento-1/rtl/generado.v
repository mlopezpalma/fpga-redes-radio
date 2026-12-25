module tmds_cnt4 (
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
        cnt <= 0;
    else
        case (c)
            2'b00:
                cnt <= cnt + d;
            default:
                cnt <= {cnt[2], cnt[1], cnt[0]};
        endcase
end

always @(posedge clk)
begin
    if (rst)
        c <= 2'b00;
    else
        case (c)
            2'b00: c <= 2'b10;
            default: c <= 2'b00;
        endcase
end

assign q = {cnt[3], cnt[2], cnt[1], cnt[0]};
endmodule

module tmds_cnt4_sign (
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
        cnt <= 0;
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

always @(posedge clk)
begin
    if (rst)
        c <= 2'b00;
    else
        case (c)
            2'b00: c <= 2'b10;
            default: c <= 2'b00;
        endcase
end

assign q = {cnt[3], cnt[2], cnt[1], cnt[0]};
endmodule

module tmds_cnt4_sign_div (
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
        cnt <= 0;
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

always @(posedge clk)
begin
    if (rst)
        c <= 2'b00;
    else
        case (c)
            2'b00: c <= 2'b10;
            default: c <= 2'b00;
        endcase
end

assign q = {cnt[3], cnt[2], cnt[1], cnt[0]};
endmodule

module tmds_cnt4_sign_div_2 (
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
        cnt <= 0;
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

always @(posedge clk)
begin
    if (rst)
        c <= 2'b00;
    else
        case (c)
            2'b00: c <= 2'b10;
            default: c <= 2'b00;
        endcase
end

assign q = {cnt[3], cnt[2], cnt[1], cnt[0]};
endmodule

module tmds_cnt4_sign_div_32 (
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
        cnt <= 0;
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

always @(posedge clk)
begin
    if (rst)
        c <= 2'b00;
    else
        case (c)
            2'b00: c <= 2'b10;
            default: c <= 2'b00;
        endcase
end

assign q = {cnt[3], cnt[2], cnt[1], cnt[0]};
endmodule

module tmds_cnt4_sign_div_32_e11 (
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
        cnt <= 0;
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

always @(posedge clk)
begin
    if (rst)
        c <= 2'b00;
    else
        case (c)
            2'b00: c <= 2'b10;
            default: c <= 2'b00;
        endcase
end

assign q = {cnt[3], cnt[2], cnt[1], cnt[0]};
endmodule
