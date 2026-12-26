module tmds_encoder_disparity (
    input wire clk,
    input wire rst,
    input wire [7:0] de,
    output reg [1:0] c,
    output reg [9:0] d,
    output reg [3:0] q,
    input wire [31:0] bank
);

    // Internal signals
    reg [2:0] cnt;
    reg [9:0] disparity;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            c <= 2'b00;
            d <= 10'b0000000000;
            q <= 4'd0;
            cnt <= 3'd0;
            disparity <= 10'd0;
        end else begin
            case (cnt)
                3'd0: begin
                    c <= de[7:6];
                    d <= {bank[31], bank[29:28], bank[25:24], bank[21:20], bank[17:16], bank[13:12], bank[9:8], bank[5:4]};
                    cnt <= 3'd1;
                end
                3'd1: begin
                    c <= de[5];
                    d <= {bank[23], bank[20:19], bank[16:15], bank[12:11], bank[8:7], bank[4:3], bank[1:0]};
                    cnt <= 3'd2;
                end
                3'd2: begin
                    c <= de[3];
                    d <= {bank[15:14], bank[11:10], bank[7:6], bank[3:2], bank[0]};
                    cnt <= 3'd3;
                end
                default: begin
                    c <= 2'b00;
                    d <= 10'b0000000000;
                    disparity <= (disparity + d) >> 1;
                    q <= disparity;
                    cnt <= 3'd0;
                end
            endcase
        end
    end

endmodule
