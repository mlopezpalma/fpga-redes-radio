module pwm #(parameter W=8) (input clk, rst, input signed [W-1:0] x, output reg y);
    localparam m = (1 << W) - 1;
    reg [W-1:0] c, d;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            c <= 0;
            d <= 0;
            y <= 0;
        end else begin
            c <= c + 1;
            if (c == 0)
                d <= ((x + (1 << (W - 1))) & m);
            y <= (c < d);
        end
    end
endmodule

module tb_pwm;
    reg clk, rst;
    reg signed [7:0] x;
    wire y;

    pwm #(.W(8)) uut (.clk(clk), .rst(rst), .x(x), .y(y));

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    initial begin
        rst = 1;
        x = -128;
        #20;
        rst = 0;
        #20;

        // Test cases
        x = -64;  #30; // Expected y: 1, 1, ..., 1 (16 times)
        x = 0;    #30; // Expected y: 1, 1, ..., 0 (8 times), 0, ...
        x = 64;   #30; // Expected y: 0, 0, ..., 0 (24 times), 1
        x = -95;  #30; // Expected y: 1, 1, ..., 0 (1 time)
        x = 95;   #30; // Expected y: 0, 0, ..., 1 (1 time)

        $stop;
    end

endmodule
